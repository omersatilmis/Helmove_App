import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/enums/app_feature.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/services/deep_link_store.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/utils/tier_limits.dart';
import 'package:helmove/core/widgets/tier_upsell_sheet.dart';
import 'package:share_plus/share_plus.dart' as share_plus;
import '../../config/mapbox_config.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/route_entity.dart';
import '../providers/map_bloc.dart';
import '../providers/map_event.dart';
import '../models/route_planner_args.dart';
import '../models/route_plan_result.dart';
import '../models/map_style_type.dart';
import '../widgets/map_search_bar.dart';
import '../widgets/map_bottom_sheet.dart';
import '../widgets/route_poi_panel.dart';
import '../widgets/navigation_overlay.dart';
import '../widgets/map_settings_sheet.dart';
import '../widgets/free_ride_start_sheet.dart';
import '../widgets/puck_skin_picker_sheet.dart';
import '../../domain/entities/puck_skin.dart';
import '../../domain/repositories/puck_skin_repository.dart';
import '../../../ride_history/domain/entities/ride_entity.dart';
import '../../../ride_history/domain/repositories/ride_repository.dart';
import '../../../ride_history/domain/services/ride_recording_service.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/polyline_codec.dart';
import '../../../../core/utils/route_geometry.dart';
import '../../../group_ride/presentation/live_ride/live_ride_controller.dart';
import '../../../group_ride/presentation/live_ride/rider_marker_factory.dart';
import '../../../roaming/presentation/controller/roaming_controller.dart';
import '../../../roaming/presentation/map/roaming_map_layer.dart';
import '../../../roaming/presentation/widgets/roam_mode_panel.dart';
import '../../../routes/presentation/widgets/share_route_sheet.dart';
import '../../../share_card/presentation/ride_summary_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../live_share/presentation/controller/live_share_controller.dart';
import '../../../../core/utils/free_ride_notifier.dart';
import '../../../../core/utils/map_route_preload_notifier.dart';

class MapPage extends StatefulWidget {
  /// null ise normal harita sekmesi. Dolu ise [RoutePlannerArgs] ile "planlama
  /// modu": grup sürüşü oluştururken organizatör başlangıç+hedef+durak+alternatif
  /// seçer, "Bu rotayı kullan" ile [RoutePlanResult] döndürür.
  final RoutePlannerArgs? plannerArgs;

  const MapPage({super.key, this.plannerArgs});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  // Stil URI'leri ve prefs anahtarı MapStyleType'ta (rota önizleme sayfası da
  // aynı seçimi kullanır — bkz. MapStyleType.styleUri / loadSaved).
  static const int _diskQuotaBytes = 200 * 1024 * 1024;
  static const int _prefetchLowResDelta = 2;
  static const int _prefetchNormalDelta = 0;
  static const double _maxZoomLevel = 16.0;
  static const Duration _cacheDebounce = Duration(milliseconds: 700);
  static const Duration _compassUpdateInterval = Duration(milliseconds: 50);
  static const double _compassDeltaThresholdDeg = 0.8;
  static const String _routeRegionPrefix = 'route_';
  static const double _fabRightPadding = 16.0;
  static const double _fabSpacing = 10.0;

  final ValueNotifier<bool> _isLoadingLocation = ValueNotifier(false);
  MapboxMap? _mapboxMap;
  TileStore? _tileStore;
  OfflineManager? _offlineManager;
  Timer? _cacheTimer;
  bool _cacheInFlight = false;
  CameraOptions? _lastCamera;
  String? _lastTileRegionId;
  double _compassRotation = 0.0;
  double _lastBearingDeg = 0.0;
  DateTime _lastCompassUpdateAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _lastActiveRouteKey;

  CircleAnnotationManager? _markerManager;
  PolylineAnnotationManager? _routeLineManager;
  PolylineAnnotationManager? _stepLineManager;
  List<PolylineAnnotation> _stepLines = [];
  CircleAnnotationManager? _poiMarkerManager;
  List<CircleAnnotation> _poiMarkers = [];
  // Async render race guard — en son rota render çağrısı kazanır.
  int _routeRenderGen = 0;
  int _markerRenderGen = 0;
  Timer? _poiScanTimer;
  bool _poiScanInFlight = false;
  String? _lastPoiSignature;
  StreamSubscription<Uri>? _deepLinkSub;

  // Navigation / ride recording
  PolylineAnnotationManager? _trailLineManager;
  PolylineAnnotation? _trailAnnotation;
  StreamSubscription<RidePoint>? _recordingSub;
  final List<Point> _trailPoints = [];
  double? _currentSpeedKmh;

  // Özgür Sürüş "hazır ol" geri sayımı. null → overlay yok; 3..1 → sayı;
  // 0 → "GO". Kayıt ancak geri sayım bitince MapStartFreeRide ile başlar.
  int? _freeRideCountdown;
  bool _freeRideStarting = false;

  // Dışarıdan (grup turu rotası, Rotalarım) yüklenen rotanın etiketi. Rota
  // harita sekmesinde kalıcı olmamalı: etiket varken üstte "geçici rota"
  // şeridi çizilir, sekmeden çıkılınca rota otomatik temizlenir.
  String? _preloadedRouteLabel;
  GoRouter? _router;

  // Live ride (grup canlı konum + ortak rota)
  late final LiveRideController _liveRide = sl<LiveRideController>();
  PointAnnotationManager? _riderAvatarManager;
  PointAnnotationManager? _riderArrowManager;
  PolylineAnnotationManager? _sharedRouteManager;
  final Map<int, PointAnnotation> _riderAvatarAnn = {};
  final Map<int, PointAnnotation> _riderArrowAnn = {};
  PolylineAnnotation? _sharedRouteAnn;
  String? _lastSharedRouteGeometry;
  Uint8List? _arrowBitmapMember;
  Uint8List? _arrowBitmapOrganizer;
  bool _liveRenderInFlight = false;
  bool _liveRenderQueued = false;
  // Avatar/ok bitmap'leri dpr 3'te üretilir; harita üzerinde logical boyut.
  static const double _riderIconSize = 1 / 3.0;
  static const double _riderArrowOrbit = 30.0; // px, avatar çevresi

  // Gezinti modu (yakındaki sürücüler)
  late final RoamingController _roaming = sl<RoamingController>();
  late final RoamingMapLayer _roamLayer = RoamingMapLayer(_roaming);

  // Canlı Konum Paylaşımı (premium) — yayıncı taraf
  late final LiveShareController _liveShare = sl<LiveShareController>();

  // Default Center: Istanbul / Turkey (longitude, latitude)
  final Point _defaultCenter = Point(coordinates: Position(28.9784, 41.0082));
  bool _didInitialGpsCenter = false;
  bool _initialCameraReady = false;
  CameraOptions? _initialCamera;

  // Tema-bağımlı harita stili (gündüz/gece). App temasını takip eder.
  late final ThemeProvider _themeProvider = sl<ThemeProvider>();
  late final String _initialStyleUri;
  String? _currentStyleUri;
  bool _styleInitialized = false;
  // Kullanıcının seçtiği harita türü (Modern/Uydu/Navigasyon) — kalıcı,
  // SharedPreferences'tan async yüklenir (varsayılan: modern).
  MapStyleType _mapStyleType = MapStyleType.modern;

  static const _prefsLastLat = 'map.last_camera.lat';
  static const _prefsLastLng = 'map.last_camera.lng';
  static const _prefsLastZoom = 'map.last_camera.zoom';

  bool _isDarkMode() {
    final mode = _themeProvider.themeMode;
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    // system: platform brightness
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return brightness == Brightness.dark;
  }

  String _resolveStyleUri() => _mapStyleType.styleUri(isDark: _isDarkMode());

  /// Planlama modu mu? (grup sürüşü rota planlayıcı olarak açıldıysa)
  bool get _isPlanning => widget.plannerArgs != null;

  @override
  void initState() {
    super.initState();
    final token = MapboxConfig.accessToken;
    if (token.isEmpty) {
      debugPrint('Mapbox access token is missing.');
    }
    MapboxOptions.setAccessToken(token);
    MapboxMapsOptions.setTileStoreUsageMode(TileStoreUsageMode.READ_AND_UPDATE);
    _currentStyleUri = _resolveStyleUri();
    _initialStyleUri = _currentStyleUri!;
    unawaited(_loadMapStyleType());
    _themeProvider.addListener(_onThemeChanged);
    _initTileStore();
    _initStylePack();
    unawaited(_resolveInitialCamera());
    if (_isPlanning) {
      // Planlama modu: deep-link dinleme, sürüş kurtarma ve live-ride dinleyici
      // devre dışı (ikinci MapPage instance'ı çakışmasın). Verilen başlangıç/hedef
      // varsa rotayı yükle.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _dispatchPlannerRoute(),
      );
    } else {
      _attachDeepLinkListener();
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkRideRecovery());
      _liveRide.addListener(_onLiveRideChanged);
      if (AppFeatureFlags.showRoamingMode) {
        _roaming.addListener(_onRoamingChanged);
      }
      _liveShare.addListener(_onLiveShareChanged);
      // Rotalar sekmesindeki "Sürüşe Başla" isteği (haritaya geçişle gelir).
      freeRideRequestNotifier.addListener(_onFreeRideRequested);
      WidgetsBinding.instance.addPostFrameCallback((_) => _onFreeRideRequested());
      // Rotalarım'daki "Haritada Aç" isteği — start/end önceden dolu.
      mapRoutePreloadNotifier.addListener(_onRoutePreloadRequested);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onRoutePreloadRequested(),
      );
    }
  }

  /// Rotalar sekmesinden / Hızlı İşlemler'den gelen serbest sürüş kaydı
  /// isteğini işler. Doğrudan kayda başlamaz; hazırlık ara katmanını açar.
  void _onFreeRideRequested() {
    if (!mounted || _isPlanning) return;
    if (!freeRideRequestNotifier.value) return;
    freeRideRequestNotifier.value = false;
    unawaited(_beginFreeRide());
  }

  /// Özgür Sürüş için ortak "ara katman" akışı: hazırlık sheet'i (GPS durumu +
  /// onay) → 3-2-1 geri sayım → gerçek kayıt (MapStartFreeRide). Hem Hızlı
  /// İşlemler köprüsü hem de haritadaki kayıt FAB'ı buradan geçer, böylece
  /// yanlışlıkla basınca anında kayıt başlamaz.
  Future<void> _beginFreeRide() async {
    if (!mounted || _freeRideStarting) return;
    final bloc = context.read<MapBloc>();
    if (bloc.state.isNavigating || bloc.state.isFreeRiding) return;

    _freeRideStarting = true;
    try {
      final confirmed = await showFreeRideStartSheet(context);
      if (confirmed != true || !mounted) return;
      await _runFreeRideCountdown();
      if (!mounted) return;
      context.read<MapBloc>().add(MapStartFreeRide());
    } finally {
      _freeRideStarting = false;
    }
  }

  /// Kayıt başlamadan önceki kısa "hazır ol" geri sayımı (3 → 2 → 1 → GO).
  Future<void> _runFreeRideCountdown() async {
    for (final n in [3, 2, 1]) {
      if (!mounted) return;
      setState(() => _freeRideCountdown = n);
      await Future.delayed(const Duration(seconds: 1));
    }
    if (!mounted) return;
    setState(() => _freeRideCountdown = 0); // 0 → "GO"
    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) setState(() => _freeRideCountdown = null);
  }

  /// Rotalarım'dan "Haritada Aç" / grup sürüşünden "Haritada Göster"
  /// isteğini işler — planlama moduna girmeden normal haritada rotayı yükler,
  /// böylece gerçek "Başlat" butonu (navigasyon) görünür kalır.
  void _onRoutePreloadRequested() {
    if (!mounted || _isPlanning) return;
    final args = mapRoutePreloadNotifier.value;
    if (args == null || args.start == null || args.end == null) return;

    final bloc = context.read<MapBloc>();
    // Aktif navigasyon sürerken rotayı değiştirmek tehlikeli: aşağıdaki
    // MapClearRoutingRequested tüm state'i (isNavigating dahil) sıfırlar ve
    // sürüş sessizce ölür. İstek tüketilmeden bırakılır — kullanıcı
    // navigasyonu bitirdiğinde bu sayfa tekrar tetiklenmez, yani istek de
    // düşer; bu bilinçli: sürüşü bölmektense yok saymak güvenli.
    if (bloc.state.isNavigating) return;

    mapRoutePreloadNotifier.value = null;
    bloc.add(MapClearRoutingRequested());
    bloc.add(
      MapSharedRouteLoaded(
        start: args.start!,
        end: args.end!,
        stops: args.stops,
        corridor: args.corridor,
      ),
    );
    setState(() => _preloadedRouteLabel = args.label);
  }

  /// Harita sekmesinden çıkıldığında dışarıdan yüklenmiş rotayı düşür.
  ///
  /// Rota "şimdi kullanılmak üzere" taşınır; kullanıcı başka sekmeye geçtiyse
  /// o iş bitmiştir. Navigasyon/serbest sürüş sürerken dokunulmaz — o durumda
  /// rota zaten aktif sürüşün parçası.
  void _onRouterLocationChanged() {
    if (!mounted || _preloadedRouteLabel == null) return;

    final location = _router?.routerDelegate.currentConfiguration.uri.path ?? '';
    if (location.startsWith('/map')) return;

    final bloc = context.read<MapBloc>();
    if (bloc.state.isNavigating || bloc.state.isFreeRiding) return;

    bloc.add(MapClearRoutingRequested());
    setState(() => _preloadedRouteLabel = null);
  }

  /// Şeritteki ✕ — rotayı ve etiketi birlikte temizler.
  void _clearPreloadedRoute() {
    context.read<MapBloc>().add(MapClearRoutingRequested());
    setState(() => _preloadedRouteLabel = null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // system temasında cihaz gündüz/gece değişince MediaQuery güncellenir.
    _maybeUpdateMapStyle();

    // Sekme değişimini yakalamak için router'ı dinle: MapPage shell branch'inde
    // dispose edilmediğinden başka sekmeye geçiş yalnızca location'dan anlaşılır.
    if (!_isPlanning && _router == null) {
      _router = GoRouter.of(context)
        ..routerDelegate.addListener(_onRouterLocationChanged);
    }
  }

  void _onThemeChanged() => _maybeUpdateMapStyle();

  void _maybeUpdateMapStyle() {
    if (!mounted) return;
    final resolved = _resolveStyleUri();
    if (resolved != _currentStyleUri) {
      _currentStyleUri = resolved;
      // MapWidget.styleUri reactive değil — stili manuel reload et.
      unawaited(_mapboxMap?.loadStyleURI(resolved) ?? Future.value());
      setState(() {}); // FAB ikonu (gündüz/gece) güncellensin
    } else if (_mapStyleType != MapStyleType.navigation) {
      // Modern/Uydu tek URI kullanır — gündüz/gece geçişi tam reload
      // gerektirmez, sadece ışık presetini güncelleriz.
      unawaited(_applyLightPreset());
    }
  }

  /// Mapbox Standard/Standard-Satellite'in dinamik ışıklandırması —
  /// `navigation-day/night-v1` gibi ayrı URI gerektirmez.
  Future<void> _applyLightPreset() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    await _mapStyleType.applyLightPreset(mapboxMap, isDark: _isDarkMode());
  }

  Future<void> _loadMapStyleType() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = MapStyleType.fromName(prefs.getString(MapStyleType.prefsKey));
    if (saved == _mapStyleType) return;
    _mapStyleType = saved;
    _maybeUpdateMapStyle();
  }

  /// Harita ayarları sheet'inden çağrılır — seçimi kalıcılaştırır ve haritayı
  /// günceller.
  Future<void> _applyMapStyleType(MapStyleType type) async {
    if (type == _mapStyleType) return;
    setState(() => _mapStyleType = type);
    _maybeUpdateMapStyle();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(MapStyleType.prefsKey, type.name);
  }

  Future<void> _resolveInitialCamera() async {
    CameraOptions? camera;

    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble(_prefsLastLat);
      final lng = prefs.getDouble(_prefsLastLng);
      final zoom = prefs.getDouble(_prefsLastZoom);
      if (lat != null && lng != null) {
        camera = CameraOptions(
          center: Point(coordinates: Position(lng, lat)),
          zoom: zoom ?? 15.0,
        );
      }
    } catch (_) {}

    if (camera == null) {
      try {
        final last = await geo.Geolocator.getLastKnownPosition();
        if (last != null) {
          camera = CameraOptions(
            center: Point(
              coordinates: Position(last.longitude, last.latitude),
            ),
            zoom: 15.0,
          );
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _initialCamera =
          camera ?? CameraOptions(center: _defaultCenter, zoom: 12.0);
      _initialCameraReady = true;
      // If we restored a real position, skip the post-load GPS jump.
      if (camera != null) _didInitialGpsCenter = true;
    });
  }

  Future<void> _persistLastCamera(CameraState state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(
        _prefsLastLat,
        state.center.coordinates.lat.toDouble(),
      );
      await prefs.setDouble(
        _prefsLastLng,
        state.center.coordinates.lng.toDouble(),
      );
      await prefs.setDouble(_prefsLastZoom, state.zoom);
    } catch (_) {}
  }

  void _attachDeepLinkListener() {
    _deepLinkSub = DeepLinkStore.instance.stream.listen(_handleDeepLink);
    final pending = DeepLinkStore.instance.consume();
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleDeepLink(pending);
      });
    }
  }

  Future<void> _initTileStore() async {
    _tileStore = await TileStore.createDefault();
    _tileStore?.setDiskQuota(_diskQuotaBytes);
  }

  Future<void> _initStylePack() async {
    _offlineManager = await OfflineManager.create();
    final styleUri = _currentStyleUri ?? _resolveStyleUri();
    try {
      await _offlineManager?.stylePack(styleUri);
    } catch (_) {
      final options = StylePackLoadOptions(
        glyphsRasterizationMode:
            GlyphsRasterizationMode.IDEOGRAPHS_RASTERIZED_LOCALLY,
        acceptExpired: true,
      );
      await _offlineManager?.loadStylePack(styleUri, options, null);
    }
  }

  @override
  void dispose() {
    _themeProvider.removeListener(_onThemeChanged);
    _cacheTimer?.cancel();
    _poiScanTimer?.cancel();
    _isLoadingLocation.dispose();
    _deepLinkSub?.cancel();
    _recordingSub?.cancel();
    _liveRide.removeListener(_onLiveRideChanged);
    if (AppFeatureFlags.showRoamingMode) {
      _roaming.removeListener(_onRoamingChanged);
    }
    _liveShare.removeListener(_onLiveShareChanged);
    freeRideRequestNotifier.removeListener(_onFreeRideRequested);
    mapRoutePreloadNotifier.removeListener(_onRoutePreloadRequested);
    _router?.routerDelegate.removeListener(_onRouterLocationChanged);
    _toastTimer?.cancel();
    _toastEntry?.remove();
    _toastEntry = null;
    super.dispose();
  }

  void _handleDeepLink(Uri uri) {
    if (!mounted) {
      return;
    }
    if (uri.scheme != 'helmove' || uri.host != 'share') {
      return;
    }

    final type = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
    if (type == 'location') {
      final lat = double.tryParse(uri.queryParameters['lat'] ?? '');
      final lng = double.tryParse(uri.queryParameters['lng'] ?? '');
      if (lat == null || lng == null) {
        return;
      }
      final label = uri.queryParameters['label'];
      final location = _buildLocation(lat, lng, label: label);
      final bloc = context.read<MapBloc>();
      bloc.add(MapClearRoutingRequested());
      bloc.add(
        MapSelectLocation(
          location,
          preferReverseGeocode: label == null || label.trim().isEmpty,
        ),
      );
      return;
    }

    if (type == 'route') {
      final startLat = double.tryParse(uri.queryParameters['startLat'] ?? '');
      final startLng = double.tryParse(uri.queryParameters['startLng'] ?? '');
      final endLat = double.tryParse(uri.queryParameters['endLat'] ?? '');
      final endLng = double.tryParse(uri.queryParameters['endLng'] ?? '');
      if (startLat == null || startLng == null || endLat == null || endLng == null) {
        return;
      }

      final startLabel = uri.queryParameters['startLabel'];
      final endLabel = uri.queryParameters['endLabel'];
      final start = _buildLocation(startLat, startLng, label: startLabel);
      final end = _buildLocation(endLat, endLng, label: endLabel);

      final stopsParam = uri.queryParameters['stops'];
      final stops = _parseStops(stopsParam);

      final bloc = context.read<MapBloc>();
      bloc.add(MapClearRoutingRequested());
      bloc.add(MapSharedRouteLoaded(start: start, end: end, stops: stops));
      return;
    }
  }

  LocationEntity _buildLocation(double lat, double lng, {String? label}) {
    final resolvedLabel = (label == null || label.trim().isEmpty)
        ? '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'
        : label;
    return LocationEntity(
      point: Point(coordinates: Position(lng, lat)),
      label: resolvedLabel,
    );
  }

  List<LocationEntity> _parseStops(String? stopsParam) {
    if (stopsParam == null || stopsParam.trim().isEmpty) {
      return const [];
    }

    final List<LocationEntity> stops = [];
    final items = stopsParam.split('|');
    for (final item in items) {
      final parts = item.split(',');
      if (parts.length != 2) {
        continue;
      }
      final lat = double.tryParse(parts[0]);
      final lng = double.tryParse(parts[1]);
      if (lat == null || lng == null) {
        continue;
      }
      stops.add(_buildLocation(lat, lng));
    }

    return stops;
  }

  void _onMapCreated(MapboxMap mapboxMap) {
    _mapboxMap = mapboxMap;
    _mapboxMap?.setPrefetchZoomDelta(_prefetchLowResDelta);
    unawaited(
      _mapboxMap?.setBounds(
        CameraBoundsOptions(maxZoom: _maxZoomLevel, minZoom: 3.0),
      ),
    );
    unawaited(_initAnnotationManagers());
    _mapboxMap?.location.updateSettings(
      LocationComponentSettings(
        enabled: true,
        pulsingEnabled: false,
        showAccuracyRing: false,
      ),
    );
    _updateMapPadding();
    unawaited(
      _mapboxMap?.compass.updateSettings(
        CompassSettings(enabled: false, visibility: false),
      ),
    );
  }

  void _updateMapPadding() {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    _mapboxMap?.setCamera(
      CameraOptions(
        padding: MbxEdgeInsets(top: 0, left: 0, bottom: bottomInset, right: 0),
      ),
    );
  }

  void _onMapLoaded(MapLoadedEventData _) {
    _mapboxMap?.setPrefetchZoomDelta(_prefetchNormalDelta);
    // Navigasyon stilinde 3D bina kapatılır (yüksek kontrast); Modern/Uydu
    // stillerin 3D binası korunur, onun yerine ışık presetini uygularız.
    if (_mapStyleType == MapStyleType.navigation) {
      unawaited(_disable3dBuildings());
    } else {
      unawaited(_applyLightPreset());
    }
    unawaited(_setupMotorcyclePuck());
    if (!_didInitialGpsCenter) {
      _didInitialGpsCenter = true;
      unawaited(_centerOnCurrentLocationSilently());
    }
  }

  // Stil her yüklendiğinde tetiklenir. İlk yüklemeyi onMapCreated/onMapLoaded
  // hallediyor; sonraki yüklemeler (gündüz/gece geçişi, map type değişimi)
  // annotation manager'ları ve puck'ı sıfırlar — bu yüzden yeniden kurup
  // mevcut rotayı tekrar çiziyoruz.
  Future<void> _onStyleLoaded(StyleLoadedEventData _) async {
    if (!_styleInitialized) {
      _styleInitialized = true;
      return;
    }
    await _initAnnotationManagers();
    if (_mapStyleType == MapStyleType.navigation) {
      await _disable3dBuildings();
    } else {
      unawaited(_applyLightPreset());
    }
    await _setupMotorcyclePuck();
    _renderCurrentState();
  }

  void _renderCurrentState() {
    if (!mounted) return;
    final state = context.read<MapBloc>().state;
    _updateMarkers(state.startPoint?.point, state.endPoint?.point);
    _renderRoutes(state.routeOptions, state.selectedRouteIndex);
    if (state.routeOptions.isNotEmpty) {
      _renderStepHighlight(
        state.routeOptions[state.selectedRouteIndex],
        state.selectedStepIndex,
      );
    }
    _updatePoiMarkers(state.routePois, selectedIndex: state.selectedPoiIndex);
    _scheduleLiveRideRender();
  }

  // ── Live ride (grup canlı konum + ortak rota) ─────────────────────────────

  void _onLiveRideChanged() {
    if (!mounted) return;
    _scheduleLiveRideRender();
    setState(() {}); // overlay (sürücü sayısı, paylaşım toggle) tazelensin
  }

  // ── Gezinti modu (yakındaki sürücüler) ─────────────────────────────────────

  void _onRoamingChanged() {
    if (!mounted) return;
    _roamLayer.scheduleRender();
    setState(() {}); // panel (sürücü sayısı, durum) tazelensin
  }

  // ── Canlı Konum Paylaşımı (premium) ────────────────────────────────────────

  void _onLiveShareChanged() {
    if (!mounted) return;
    setState(() {}); // "canlı yayında" rozeti tazelensin
  }

  /// Eşzamanlı render'ları serileştirir: bir render sürerken gelen istekler
  /// tek bir kuyruğa düşer (annotation manager'larda yarış olmasın).
  void _scheduleLiveRideRender() {
    if (_liveRenderInFlight) {
      _liveRenderQueued = true;
      return;
    }
    _liveRenderInFlight = true;
    unawaited(() async {
      try {
        await _renderLiveRide();
      } finally {
        _liveRenderInFlight = false;
        if (_liveRenderQueued) {
          _liveRenderQueued = false;
          _scheduleLiveRideRender();
        }
      }
    }());
  }

  Future<void> _renderLiveRide() async {
    await _renderSharedRoute();
    await _renderRiders();
  }

  Future<void> _renderSharedRoute() async {
    final manager = _sharedRouteManager;
    if (manager == null || !mounted) return;

    final route = _liveRide.sharedRoute;
    final geometry = route?.geometry;

    // Grup rotası "Haritada Göster" ile routing state'ine taşındıysa aynı
    // güzergâh zaten gerçek rota çizgisi olarak çiziliyor; dekoratif mor
    // katmanı çizmek yolu iki kez göstermek olur.
    final mapState = context.read<MapBloc>().state;
    final drawnAsActiveRoute =
        mapState.routeCorridor.isNotEmpty && mapState.isRouteActive;

    final hasRoute = _liveRide.isActive &&
        geometry != null &&
        geometry.isNotEmpty &&
        !drawnAsActiveRoute;

    if (!hasRoute) {
      if (_sharedRouteAnn != null || _lastSharedRouteGeometry != null) {
        await manager.deleteAll();
        _sharedRouteAnn = null;
        _lastSharedRouteGeometry = null;
      }
      return;
    }

    if (geometry == _lastSharedRouteGeometry && _sharedRouteAnn != null) {
      return; // değişmedi
    }

    final points = PolylineCodec.decode(geometry);
    await manager.deleteAll();
    _sharedRouteAnn = null;
    if (points.length < 2) {
      _lastSharedRouteGeometry = null;
      return;
    }

    // Ortak rota rengi: kendi rota çizgimizden farklı (mor), gece/gündüz görünür.
    _sharedRouteAnn = await manager.create(
      PolylineAnnotationOptions(
        geometry: LineString(coordinates: points.map((p) => p.coordinates).toList()),
        lineColor: const Color(0xFF7C4DFF).value,
        lineWidth: 6.0,
        lineOpacity: 0.9,
      ),
    );
    _lastSharedRouteGeometry = geometry;
  }

  Future<void> _renderRiders() async {
    final avatarManager = _riderAvatarManager;
    final arrowManager = _riderArrowManager;
    if (avatarManager == null || arrowManager == null) return;

    if (!_liveRide.isActive) {
      if (_riderAvatarAnn.isNotEmpty || _riderArrowAnn.isNotEmpty) {
        await avatarManager.deleteAll();
        await arrowManager.deleteAll();
        _riderAvatarAnn.clear();
        _riderArrowAnn.clear();
      }
      return;
    }

    final riders = _liveRide.riders;
    final activeIds = riders.map((r) => r.userId).toSet();

    // Ayrılan sürücülerin marker'larını sil.
    final removed = _riderAvatarAnn.keys
        .where((id) => !activeIds.contains(id))
        .toList();
    for (final id in removed) {
      final avatar = _riderAvatarAnn.remove(id);
      if (avatar != null) await avatarManager.delete(avatar);
      final arrow = _riderArrowAnn.remove(id);
      if (arrow != null) await arrowManager.delete(arrow);
    }

    for (final rider in riders) {
      final point = Point(coordinates: Position(rider.lng, rider.lat));
      final headingDeg = rider.heading ?? 0.0;
      final offset = _arrowOffsetFor(headingDeg);

      final existingAvatar = _riderAvatarAnn[rider.userId];
      if (existingAvatar != null) {
        existingAvatar.geometry = point;
        await avatarManager.update(existingAvatar);
        final existingArrow = _riderArrowAnn[rider.userId];
        if (existingArrow != null) {
          existingArrow.geometry = point;
          existingArrow.iconRotate = headingDeg;
          existingArrow.iconOffset = offset;
          await arrowManager.update(existingArrow);
        }
        continue;
      }

      // Yeni sürücü — avatar + ok oluştur.
      final ringColor = rider.isOrganizer
          ? const Color(0xFFFFB300)
          : const Color(0xFF2962FF);
      final avatarBytes = await RiderMarkerFactory.buildAvatar(
        userId: rider.userId,
        photoUrl: rider.profilePictureUrl,
        displayName: rider.displayName,
        ringColor: ringColor,
      );
      if (!mounted || !_liveRide.isActive) return;

      final arrowBytes = await _arrowBitmapFor(rider.isOrganizer);
      if (!mounted || !_liveRide.isActive) return;

      final arrow = await arrowManager.create(
        PointAnnotationOptions(
          geometry: point,
          image: arrowBytes,
          iconSize: _riderIconSize,
          iconRotate: headingDeg,
          iconOffset: offset,
        ),
      );
      _riderArrowAnn[rider.userId] = arrow;

      final avatar = await avatarManager.create(
        PointAnnotationOptions(
          geometry: point,
          image: avatarBytes,
          iconSize: _riderIconSize,
          textField: rider.displayName,
          textOffset: [0.0, 1.6],
          textSize: 12.0,
          textColor: Colors.white.value,
          textHaloColor: Colors.black.value,
          textHaloWidth: 1.4,
          textAnchor: TextAnchor.TOP,
        ),
      );
      _riderAvatarAnn[rider.userId] = avatar;
    }
  }

  /// Heading yönünde avatar çevresine ok yerleştirmek için piksel offset.
  /// Heading 0 = kuzey (yukarı). iconOffset y ekseni aşağı pozitif.
  List<double> _arrowOffsetFor(double headingDeg) {
    final rad = headingDeg * math.pi / 180.0;
    final x = _riderArrowOrbit * math.sin(rad);
    final y = -_riderArrowOrbit * math.cos(rad);
    return [x, y];
  }

  Future<Uint8List> _arrowBitmapFor(bool isOrganizer) async {
    if (isOrganizer) {
      return _arrowBitmapOrganizer ??=
          await RiderMarkerFactory.buildArrow(color: const Color(0xFFFFB300));
    }
    return _arrowBitmapMember ??=
        await RiderMarkerFactory.buildArrow(color: const Color(0xFF2962FF));
  }

  Future<void> _centerOnCurrentLocationSilently() async {
    try {
      if (!await geo.Geolocator.isLocationServiceEnabled()) return;
      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        return;
      }
      final position = await geo.Geolocator.getCurrentPosition();
      if (!mounted) return;
      final center = Point(
        coordinates: Position(position.longitude, position.latitude),
      );
      await _mapboxMap?.setCamera(CameraOptions(center: center, zoom: 15.0));
    } catch (_) {}
  }

  void _onCameraChanged(CameraChangedEventData event) {
    final now = DateTime.now();
    final bearing = event.cameraState.bearing;
    final delta = (bearing - _lastBearingDeg).abs();
    final shouldUpdate =
        delta >= _compassDeltaThresholdDeg ||
        now.difference(_lastCompassUpdateAt) >= _compassUpdateInterval;

    if (!shouldUpdate) return;

    _lastBearingDeg = bearing;
    _lastCompassUpdateAt = now;
    _updateCompassRotation(bearing);
  }

  void _onMapIdle(MapIdleEventData _) async {
    await _captureCameraState();

    // Update MapCenter in Bloc for search proximity
    if (mounted && _mapboxMap != null) {
      final mapboxMap = _mapboxMap!;
      final cameraState = await mapboxMap.getCameraState();
      final camera = CameraOptions(
        center: cameraState.center,
        zoom: cameraState.zoom,
        bearing: cameraState.bearing,
        pitch: cameraState.pitch,
        padding: cameraState.padding,
      );
      final bounds = await mapboxMap.coordinateBoundsForCamera(camera);
      if (mounted) {
        context.read<MapBloc>().add(
          MapCameraMoved(cameraState.center, bounds: bounds),
        );
      }
    }
  }

  Future<void> _captureCameraState() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    final cameraState = await mapboxMap.getCameraState();
    _lastCamera = CameraOptions(
      center: cameraState.center,
      zoom: cameraState.zoom,
      bearing: cameraState.bearing,
      pitch: cameraState.pitch,
      padding: cameraState.padding,
    );
    unawaited(_persistLastCamera(cameraState));
  }

  void _updateCompassRotation(double bearing) {
    final next = -bearing * math.pi / 180.0;
    if ((next - _compassRotation).abs() < 0.001) return;
    if (!mounted) return;
    setState(() {
      _compassRotation = next;
    });
  }

  Future<void> _disable3dBuildings() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    final layers = await mapboxMap.style.getStyleLayers();
    for (final layer in layers) {
      if (layer == null) continue;
      if (layer.type == 'fill-extrusion') {
        await mapboxMap.style.removeStyleLayer(layer.id);
      }
    }
  }

  Future<void> _initAnnotationManagers() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    _markerManager = await mapboxMap.annotations
        .createCircleAnnotationManager();
    _routeLineManager = await mapboxMap.annotations
        .createPolylineAnnotationManager();
    await _routeLineManager?.setLineCap(LineCap.ROUND);
    await _routeLineManager?.setLineJoin(LineJoin.ROUND);
    _stepLineManager = await mapboxMap.annotations
        .createPolylineAnnotationManager();
    await _stepLineManager?.setLineCap(LineCap.ROUND);
    await _stepLineManager?.setLineJoin(LineJoin.ROUND);
    _trailLineManager = await mapboxMap.annotations
        .createPolylineAnnotationManager();
    await _trailLineManager?.setLineCap(LineCap.ROUND);
    await _trailLineManager?.setLineJoin(LineJoin.ROUND);
    // Ortak rota (grup) — kendi rota çizgimizin üstünde, ayrı renk.
    _sharedRouteManager = await mapboxMap.annotations
        .createPolylineAnnotationManager();
    await _sharedRouteManager?.setLineCap(LineCap.ROUND);
    await _sharedRouteManager?.setLineJoin(LineJoin.ROUND);
    _poiMarkerManager = await mapboxMap.annotations
        .createCircleAnnotationManager();
    // Diğer sürücüler: önce oklar (alt katman), sonra avatarlar (üst katman).
    _riderArrowManager = await mapboxMap.annotations
        .createPointAnnotationManager();
    // Ok, harita ile hizalı dönsün (harita döndüğünde yön doğru kalsın).
    await _riderArrowManager?.setIconRotationAlignment(
      IconRotationAlignment.MAP,
    );
    _riderAvatarManager = await mapboxMap.annotations
        .createPointAnnotationManager();
    // Stil reload sonrası eski annotation referansları geçersiz — sıfırla.
    _riderAvatarAnn.clear();
    _riderArrowAnn.clear();
    _sharedRouteAnn = null;
    _lastSharedRouteGeometry = null;
    // Harita zaten aktif bir grup sürüşüyle açıldıysa canlı katmanı çiz.
    if (_liveRide.isActive) _scheduleLiveRideRender();
    // Gezinti modu katmanı (kendi render'ını attach içinde tetikler).
    if (AppFeatureFlags.showRoamingMode && !_isPlanning) {
      await _roamLayer.attach(mapboxMap);
    }
  }

  Future<void> _onMapTap(MapContentGestureContext gestureContext) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;

    // Clear previous selection if any
    context.read<MapBloc>().add(MapSelectLocation(null));

    // 1. Get screen coordinate for querying features
    final screenCoord = await mapboxMap.pixelForCoordinate(
      gestureContext.point,
    );

    final poiFeature = await _queryRenderedFeature(
      mapboxMap,
      screenCoord,
      const ['poi-label', 'transit-label', 'road-label'],
    );

    if (poiFeature != null) {
      final location = _buildLocationFromFeature(
        poiFeature,
        fallbackPoint: gestureContext.point,
      );
      if (location != null && mounted) {
        context.read<MapBloc>().add(MapSelectLocation(location));
      }
      return;
    }

    final placeFeature =
        await _queryRenderedFeature(mapboxMap, screenCoord, const [
          'place-label',
          'locality-label',
          'neighborhood-label',
          'settlement-subdivision-label',
          'hamlet-label',
          'settlement-major-label',
          'settlement-minor-label',
          'natural-point-label',
          'water-point-label',
        ]);

    if (placeFeature != null) {
      final location = _buildLocationFromFeature(
        placeFeature,
        fallbackPoint: gestureContext.point,
      );
      
      final props = placeFeature['properties'] as Map?;
      final type = props?['type'] as String? ?? props?['class'] as String?;
      
      List<String>? geocodeTypes;
      if (type == 'district') {
        geocodeTypes = ['district', 'place', 'region', 'country'];
      } else if (type == 'neighborhood' || type == 'suburb' || type == 'locality') {
        geocodeTypes = ['neighborhood', 'locality', 'district', 'place', 'region', 'country'];
      } else if (type == 'settlement' || type == 'city' || type == 'place') {
        geocodeTypes = ['place', 'region', 'country'];
      }

      if (location != null && mounted) {
        context.read<MapBloc>().add(
          MapSelectLocation(
            location, 
            preferReverseGeocode: true,
            reverseGeocodeTypes: geocodeTypes,
          ),
        );
      }
      return;
    }
  }

  Future<void> _onMapLongTap(MapContentGestureContext gestureContext) async {
    // 1. Select the point and use reverse geocoding for label
    if (mounted) {
      context.read<MapBloc>().add(
        MapSelectLocation(
          LocationEntity(
            point: gestureContext.point,
            label: LocationEntity.selectedLocationLabel,
          ),
          preferReverseGeocode: true,
        ),
      );
    }
  }

  Future<Map<String, dynamic>?> _queryRenderedFeature(
    MapboxMap mapboxMap,
    ScreenCoordinate screenCoord,
    List<String> layerIds,
  ) async {
    final features = await mapboxMap.queryRenderedFeatures(
      RenderedQueryGeometry.fromScreenCoordinate(screenCoord),
      RenderedQueryOptions(layerIds: layerIds),
    );
    if (features.isEmpty) return null;
    final dynamic queriedRenderedFeature = features.first;
    final Map? feature =
        queriedRenderedFeature?.queriedFeature?.feature as Map?;
    if (feature == null) return null;
    return feature.cast<String, dynamic>();
  }

  LocationEntity? _buildLocationFromFeature(
    Map<String, dynamic> feature, {
    required Point fallbackPoint,
  }) {
    final properties = feature['properties'] as Map?;
    final geometry = feature['geometry'] as Map?;
    final coordinates = geometry?['coordinates'] as List?;

    Point point = fallbackPoint;
    if (coordinates != null && coordinates.length >= 2) {
      final lng = (coordinates[0] as num).toDouble();
      final lat = (coordinates[1] as num).toDouble();
      point = Point(coordinates: Position(lng, lat));
    }

    final label =
        _firstNonEmptyProperty(properties, const [
          'name',
          'name_tr',
          'name:tr',
          'name_en',
        ]) ??
        LocationEntity.selectedLocationLabel;

    final subtitle = _buildSubtitle(properties, label);
    final context = _buildContext(properties, label);
    final country = _firstNonEmptyProperty(properties, const [
      'country',
      'country_name',
    ]);

    return LocationEntity(
      point: point,
      label: label,
      placeName: label,
      subtitle: subtitle,
      country: country,
      context: context,
    );
  }

  String? _firstNonEmptyProperty(Map? props, List<String> keys) {
    if (props == null) return null;
    for (final key in keys) {
      final value = props[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  String? _buildSubtitle(Map? props, String label) {
    final parts = _buildContext(props, label);
    if (parts == null || parts.isEmpty) return null;
    return parts.join(', ');
  }

  List<String>? _buildContext(Map? props, String label) {
    if (props == null) return null;
    final parts = <String>[];

    // Mapbox label features often have 'type' or 'class' property
    final type = props['type'] as String? ?? props['class'] as String?;

    bool canIncludeNeighborhood = true;
    bool canIncludeDistrict = true;
    bool canIncludePlace = true;
    bool canIncludeRegion = true;

    if (type == 'district') {
      // If it's a district, we only want the city (place)
      canIncludeNeighborhood = false;
      canIncludeDistrict = false;
    } else if (type == 'neighborhood' || type == 'suburb' || type == 'locality') {
      // If it's a neighborhood, we want district and city
      canIncludeNeighborhood = false;
    }

    void add(String key, bool allowed) {
      if (!allowed) return;
      final value = props[key];
      if (value is String && value.trim().isNotEmpty) {
        final trimmed = value.trim();
        // Don't add if it matches the label or already in parts
        if (trimmed.toLowerCase() != label.toLowerCase() &&
            !parts.contains(trimmed)) {
          parts.add(trimmed);
        }
      }
    }

    add('neighborhood', canIncludeNeighborhood);
    add('locality', canIncludeNeighborhood);
    add('district', canIncludeDistrict);
    add('place', canIncludePlace);

    // If it's a place label feature (district/neighborhood), we usually want to be concise.
    // If we found a city (place), we can skip region/country based on user's "sadece" request.
    final hasPlace = parts.any((p) => p.isNotEmpty); // Simple check if we added anything yet
    final isGeneralPlace = type != null && (type == 'district' || type == 'neighborhood' || type == 'suburb' || type == 'locality');

    add('region', canIncludeRegion && (!isGeneralPlace || !hasPlace));
    add('country', !isGeneralPlace || !hasPlace);
    
    return parts.isEmpty ? null : parts;
  }

  Future<void> _updateMarkers(Point? start, Point? end) async {
    final manager = _markerManager;
    if (manager == null) return;

    // Race guard: ardışık çağrılar üst üste bindiğinde (yeni rota seçimi
    // birden fazla state emit ediyor) geç biten eski çağrının marker'ı geri
    // bırakmasını engelle — en son çağrı kazanır (bkz. _renderRoutes).
    final gen = ++_markerRenderGen;

    // Tekil delete yerine deleteAll: yarış anında referansı kaybolan eski
    // bitiş noktaları da temizlensin (bu manager yalnızca bitiş marker'ını
    // tutuyor).
    try {
      await manager.deleteAll();
    } catch (e) {
      debugPrint("Error deleting markers: $e");
    }

    if (gen != _markerRenderGen) return; // daha yeni bir çağrı devraldı

    // Başlangıç (yeşil) marker'ı çizilmiyor — kullanıcının konumu zaten motor
    // puck'ı ile gösteriliyor; başlangıç noktasında ayrıca nokta gerekmez.

    if (end != null) {
      try {
        final created = await manager.create(
          CircleAnnotationOptions(
            geometry: end,
            circleColor: Colors.redAccent.toARGB32(),
            circleRadius: 6,
            circleStrokeColor: Colors.white.toARGB32(),
            circleStrokeWidth: 2,
          ),
        );
        if (gen != _markerRenderGen) {
          // Biz create beklerken yeni çağrı geldi — bu marker artık bayat.
          try {
            await manager.delete(created);
          } catch (_) {}
        }
      } catch (e) {
        debugPrint("Error creating end marker: $e");
      }
    }
  }

  Future<void> _renderRoutes(
    List<RouteEntity> routes,
    int selectedIndex,
  ) async {
    final manager = _routeLineManager;
    if (manager == null) return;

    // Race guard: clear + yeni rota hızlı ardışık gelince, geç biten eski
    // render'ın eski rotayı geri çizmesini engelle. En son çağrı kazanır.
    final gen = ++_routeRenderGen;

    try {
      await manager.deleteAll();
    } catch (e) {
      debugPrint("Error clearing route lines: $e");
    }

    if (gen != _routeRenderGen || routes.isEmpty) return;

    final options = <PolylineAnnotationOptions>[];
    for (var i = 0; i < routes.length; i++) {
      final route = routes[i];
      final isSelected = i == selectedIndex;

      options.addAll(
        _buildRoutePolylineOptions(
          route,
          routeIndex: i,
          isSelected: isSelected,
        ),
      );
    }

    await manager.createMulti(options);
    // Bu render tamamlanırken yeni bir render başladıysa, çizdiklerimizi geri al.
    if (gen != _routeRenderGen) {
      try {
        await manager.deleteAll();
      } catch (_) {}
    }
  }

  /// Seçili rota — marka turuncusu.
  static const _routeSelectedColor = AppColors.primary;

  // Alternatif (seçili olmayan) rota tema-bağımlı: gecede açık gri-mavi
  // (koyu harita üzerinde görünür), gündüzde koyu gri.
  Color get _routeUnselectedColor =>
      _isDarkMode() ? const Color(0xFFAAB8CC) : const Color(0xFF556677);

  // Casing (rota kenarlığı) tema-bağımlı: gündüzde beyaz, gecede koyu —
  // böylece rota çizgisi haritanın yeşil/açık yollarından her zaman ayrışır.
  // Gece tonu haritanın kendi zeminiyle (AppColors.darkBackground) aynı sıcak
  // koyulukta: eskiden lacivert #002B55 idi ve turuncu çizgiyle çakışıyordu.
  Color get _routeCasingColor =>
      _isDarkMode() ? const Color(0xFF12100E) : Colors.white;

  // Casing ile asıl çizginin genişlik farkı. Casing eskiden 11'e karşı 6'ydı;
  // görünen kalınlığın yarısından fazlası kenarlık olduğu için rota gece
  // modunda "siyah çizgi" gibi okunuyordu. Fark daraltıldı, renk baskın.
  static const double _routeCasingWidth = 9.5;
  static const double _routeSelectedWidth = 7.0;

  List<PolylineAnnotationOptions> _buildRoutePolylineOptions(
    RouteEntity route, {
    required int routeIndex,
    required bool isSelected,
  }) {
    if (!isSelected) {
      return [
        _simpleRouteLine(
          route,
          routeIndex: routeIndex,
          isSelected: false,
          color: _routeUnselectedColor,
        ),
      ];
    }

    // Casing (rota altındaki kenarlık) — kontrast için. Tema-bağımlı renk,
    // tam opak ve geniş ki rota her zemin üzerinde net ayrışsın.
    final casingOpt = PolylineAnnotationOptions(
      geometry: route.geometry,
      lineColor: _routeCasingColor.toARGB32(),
      lineWidth: _routeCasingWidth,
      lineOpacity: 0.95,
      lineSortKey: 0,
      customData: <String, Object>{'routeIndex': routeIndex},
    );

    final congestion = route.congestion;
    final coords = route.geometry.coordinates;
    if (congestion == null || congestion.isEmpty || coords.length < 2) {
      return [
        casingOpt,
        _simpleRouteLine(
          route,
          routeIndex: routeIndex,
          isSelected: true,
          color: _routeSelectedColor,
        ),
      ];
    }

    final segments = <PolylineAnnotationOptions>[casingOpt];
    final points = <Point>[];
    String current = _congestionForIndex(0, congestion);
    points.add(Point(coordinates: coords[0]));

    for (var i = 0; i < coords.length - 1; i++) {
      final nextPoint = Point(coordinates: coords[i + 1]);
      final level = _congestionForIndex(i, congestion);
      if (level != current && points.length > 1) {
        segments.add(_segmentLine(points, routeIndex, current));
        points.clear();
        points.add(Point(coordinates: coords[i]));
        current = level;
      }
      points.add(nextPoint);
    }

    if (points.length > 1) {
      segments.add(_segmentLine(points, routeIndex, current));
    }

    return segments;
  }

  PolylineAnnotationOptions _simpleRouteLine(
    RouteEntity route, {
    required int routeIndex,
    required bool isSelected,
    required Color color,
  }) {
    return PolylineAnnotationOptions(
      geometry: route.geometry,
      lineColor: color.toARGB32(),
      lineWidth: isSelected ? _routeSelectedWidth : 4.0,
      lineOpacity: isSelected ? 0.95 : 0.6,
      lineSortKey: isSelected ? 2 : 1,
      customData: <String, Object>{'routeIndex': routeIndex},
    );
  }

  PolylineAnnotationOptions _segmentLine(
    List<Point> points,
    int routeIndex,
    String congestionLevel,
  ) {
    return PolylineAnnotationOptions(
      geometry: LineString.fromPoints(points: List<Point>.from(points)),
      lineColor: _congestionColor(congestionLevel).toARGB32(),
      lineWidth: _routeSelectedWidth,
      lineOpacity: 0.95,
      lineSortKey: 3,
      customData: <String, Object>{'routeIndex': routeIndex},
    );
  }

  String _congestionForIndex(int index, List<String> congestion) {
    if (index < 0) return 'unknown';
    if (index >= congestion.length) {
      return congestion.isNotEmpty ? congestion.last : 'unknown';
    }
    return congestion[index];
  }

  Color _congestionColor(String level) {
    switch (level.trim().toLowerCase()) {
      case 'low':
        return const Color(0xFF2E7D32);
      case 'moderate':
        return const Color(0xFFF9A825);
      case 'heavy':
        return const Color(0xFFE65100);
      case 'severe':
        return const Color(0xFFB71C1C);
      default:
        return const Color(0xFF2E7DFF);
    }
  }

  String _routeSignature(RouteEntity route) {
    final coords = route.geometry.coordinates;
    if (coords.isEmpty) {
      return '${route.distanceMeters.toStringAsFixed(1)}_${route.durationSeconds}';
    }

    final first = coords.first;
    final last = coords.last;
    return '${coords.length}_${route.distanceMeters.toStringAsFixed(1)}_${route.durationSeconds}_${first.lng.toStringAsFixed(4)}_${first.lat.toStringAsFixed(4)}_${last.lng.toStringAsFixed(4)}_${last.lat.toStringAsFixed(4)}';
  }

  Future<void> _fitCameraToRoute(RouteEntity route) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;

    final points = route.geometry.coordinates
        .map((pos) => Point(coordinates: pos))
        .toList();
    if (points.isEmpty) return;

    final camera = await mapboxMap.cameraForCoordinatesPadding(
      points,
      CameraOptions(bearing: 0, pitch: 0),
      MbxEdgeInsets(top: 180, left: 40, bottom: 200, right: 40),
      _maxZoomLevel,
      null,
    );
    await mapboxMap.setCamera(camera);
  }

  Future<void> _renderStepHighlight(RouteEntity? route, int? stepIndex) async {
    final manager = _stepLineManager;
    if (manager == null) return;

    try {
      if (_stepLines.isNotEmpty) {
        await manager.deleteAll();
      }
    } catch (e) {
      debugPrint('Error clearing step line: $e');
    } finally {
      _stepLines = [];
    }

    if (route == null || stepIndex == null) return;
    if (stepIndex < 0 || stepIndex >= route.steps.length) return;
    final step = route.steps[stepIndex];
    final geometry = step.geometry;
    if (geometry == null) return;

    final options = PolylineAnnotationOptions(
      geometry: geometry,
      lineColor: const Color(0xFFFFC107).toARGB32(),
      lineWidth: 8.0,
      lineOpacity: 0.95,
      lineSortKey: 4,
    );

    final created = await manager.create(options);
    _stepLines = [created];
  }

  void _scheduleRoutePoiScan(RouteEntity route) {
    _poiScanTimer?.cancel();
    _poiScanTimer = Timer(const Duration(milliseconds: 900), () {
      _collectRoutePois(route);
    });
  }

  Future<void> _collectRoutePois(RouteEntity route) async {
    if (_poiScanInFlight) return;
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;

    final coords = route.geometry.coordinates;
    if (coords.length < 2) return;

    final signature =
        '${coords.length}-${route.distanceMeters.toStringAsFixed(1)}';
    if (_lastPoiSignature == signature) return;
    _lastPoiSignature = signature;

    _poiScanInFlight = true;
    try {
      final poiSet = <String>{};
      final poiList = <LocationEntity>[];
      final sampleTarget = 30;
      final stride = (coords.length / sampleTarget).ceil().clamp(
        1,
        coords.length,
      );

      for (var i = 0; i < coords.length; i += stride) {
        final point = Point(coordinates: coords[i]);
        final screen = await mapboxMap.pixelForCoordinate(point);
        final features = await mapboxMap.queryRenderedFeatures(
          RenderedQueryGeometry.fromScreenCoordinate(screen),
          RenderedQueryOptions(
            layerIds: [
              'poi-label',
              'transit-label',
              'road-label',
              'natural-point-label',
              'water-point-label',
            ],
          ),
        );

        for (final item in features) {
          final queriedFeature = item?.queriedFeature;
          final Map? feature = queriedFeature?.feature as Map?;
          final Map? properties = feature?['properties'] as Map?;
          final String? label = properties?['name'] as String?;
          final Map? geometry = feature?['geometry'] as Map?;
          final List? coordinates = geometry?['coordinates'] as List?;
          if (label == null || coordinates == null || coordinates.length < 2) {
            continue;
          }
          final lng = (coordinates[0] as num).toDouble();
          final lat = (coordinates[1] as num).toDouble();
          final key =
              '${label.toLowerCase()}_${lng.toStringAsFixed(4)}_${lat.toStringAsFixed(4)}';
          if (poiSet.contains(key)) continue;
          poiSet.add(key);
          poiList.add(
            LocationEntity(
              point: Point(coordinates: Position(lng, lat)),
              label: label,
            ),
          );
          if (poiList.length >= 12) break;
        }

        if (poiList.length >= 12) break;
      }

      if (mounted) {
        context.read<MapBloc>().add(MapRoutePoisUpdated(poiList));
      }
    } catch (e) {
      debugPrint('Route POI scan error: $e');
    } finally {
      _poiScanInFlight = false;
    }
  }

  Future<void> _updatePoiMarkers(
    List<LocationEntity> pois, {
    int? selectedIndex,
  }) async {
    final manager = _poiMarkerManager;
    if (manager == null) return;

    try {
      if (_poiMarkers.isNotEmpty) {
        await manager.deleteAll();
      }
    } catch (e) {
      debugPrint('Error clearing POI markers: $e');
    } finally {
      _poiMarkers = [];
    }

    if (pois.isEmpty) return;
    final options = <CircleAnnotationOptions>[];
    for (var i = 0; i < pois.length; i++) {
      final poi = pois[i];
      final isSelected = selectedIndex != null && selectedIndex == i;
      options.add(
        CircleAnnotationOptions(
          geometry: poi.point,
          circleColor: isSelected
              ? const Color(0xFF2E7DFF).toARGB32()
              : const Color(0xFFFFC107).toARGB32(),
          circleRadius: isSelected ? 7 : 5,
          circleStrokeColor: isSelected
              ? Colors.white.toARGB32()
              : Colors.black.toARGB32(),
          circleStrokeWidth: isSelected ? 1.6 : 1.2,
        ),
      );
    }
    final created = await manager.createMulti(options);
    _poiMarkers = created.whereType<CircleAnnotation>().toList();
  }

  Future<void> _focusOnPoi(LocationEntity poi) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    try {
      await mapboxMap.setCamera(CameraOptions(center: poi.point, zoom: 15.0));
    } catch (e) {
      debugPrint('POI focus error: $e');
    }
  }

  void _scheduleRouteCache(RouteEntity route) {
    _cacheTimer?.cancel();
    _cacheTimer = Timer(_cacheDebounce, () => _cacheRouteRegion(route));
  }

  Future<void> _cacheRouteRegion(RouteEntity route) async {
    if (_cacheInFlight) return;
    final mapboxMap = _mapboxMap;
    final tileStore = _tileStore;
    if (mapboxMap == null || tileStore == null) return;

    final points = route.geometry.coordinates
        .map((pos) => Point(coordinates: pos))
        .toList();
    if (points.isEmpty) return;

    _cacheInFlight = true;
    try {
      final camera = await mapboxMap.cameraForCoordinatesPadding(
        points,
        CameraOptions(bearing: 0, pitch: 0),
        MbxEdgeInsets(top: 180, left: 40, bottom: 200, right: 40),
        _maxZoomLevel,
        null,
      );
      final bounds = await mapboxMap.coordinateBoundsForCamera(camera);
      if (bounds.infiniteBounds) return;

      final geometry = _boundsToPolygon(bounds);
      final zoom = camera.zoom ?? _maxZoomLevel;
      final int minZoom = (zoom - 2).floor().clamp(0, 14).toInt();
      final int maxZoom = (zoom + 1).ceil().clamp(minZoom + 1, 16).toInt();
      final regionId =
          '$_routeRegionPrefix${_tileRegionIdFor(bounds, minZoom, maxZoom)}';
      if (regionId == _lastTileRegionId) return;
      if (await _tileRegionExists(tileStore, regionId)) {
        _lastTileRegionId = regionId;
        await _clearOldCache(tileStore, keepRegionId: regionId);
        return;
      }

      final options = TileRegionLoadOptions(
        geometry: geometry.toJson().cast<String?, Object?>(),
        descriptorsOptions: [
          TilesetDescriptorOptions(
            styleURI: _currentStyleUri ?? _resolveStyleUri(),
            minZoom: minZoom,
            maxZoom: maxZoom,
            pixelRatio: 1.0,
          ),
        ],
        metadata: <String?, Object?>{
          'regionId': regionId,
          'minZoom': minZoom,
          'maxZoom': maxZoom,
          'kind': 'route',
        },
        acceptExpired: true,
        networkRestriction: NetworkRestriction.NONE,
      );

      await tileStore.loadTileRegion(regionId, options, null);
      _lastTileRegionId = regionId;
      await _clearOldCache(tileStore, keepRegionId: regionId);
    } catch (e) {
      debugPrint('Route cache error: $e');
    } finally {
      _cacheInFlight = false;
    }
  }

  Future<void> _clearOldCache(
    TileStore tileStore, {
    String? keepRegionId,
  }) async {
    try {
      final regions = await tileStore.allTileRegions();
      for (final region in regions) {
        final id = region.id;
        if (!id.startsWith(_routeRegionPrefix)) continue;
        if (keepRegionId != null && id == keepRegionId) continue;
        try {
          await tileStore.removeRegion(id);
        } catch (e) {
          debugPrint('Failed to remove tile region $id: $e');
        }
      }
      if (keepRegionId == null) {
        _lastTileRegionId = null;
      }
    } catch (e) {
      debugPrint('Tile cache cleanup failed: $e');
    }
  }

  Future<bool> _tileRegionExists(TileStore tileStore, String id) async {
    try {
      await tileStore.tileRegion(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  String _tileRegionIdFor(CoordinateBounds bounds, int minZoom, int maxZoom) {
    double q(num v) => (v * 1000).roundToDouble() / 1000;
    final sw = bounds.southwest.coordinates;
    final ne = bounds.northeast.coordinates;
    return 'z$minZoom-$maxZoom'
        '_${q(sw.lat)}_${q(sw.lng)}_${q(ne.lat)}_${q(ne.lng)}';
  }

  Polygon _boundsToPolygon(CoordinateBounds bounds) {
    final sw = bounds.southwest.coordinates;
    final ne = bounds.northeast.coordinates;
    final west = sw.lng.toDouble();
    final south = sw.lat.toDouble();
    final east = ne.lng.toDouble();
    final north = ne.lat.toDouble();

    return Polygon.fromPoints(
      points: [
        [
          Point(coordinates: Position(west, south)),
          Point(coordinates: Position(east, south)),
          Point(coordinates: Position(east, north)),
          Point(coordinates: Position(west, north)),
          Point(coordinates: Position(west, south)),
        ],
      ],
    );
  }

  Future<void> _determinePosition() async {
    _isLoadingLocation.value = true;
    final l10n = AppLocalizations.of(context)!;
    try {
      bool serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        _showSnackBar(l10n.map_location_services_disabled);
        return;
      }

      geo.LocationPermission permission =
          await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
        if (permission == geo.LocationPermission.denied) {
          if (!mounted) return;
          _showSnackBar(l10n.map_location_permission_denied);
          return;
        }
      }

      final position = await geo.Geolocator.getCurrentPosition();
      if (!mounted) return;
      final center = Point(
        coordinates: Position(position.longitude, position.latitude),
      );
      await _mapboxMap?.setCamera(CameraOptions(center: center, zoom: 15.0));
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(l10n.map_location_error);
    } finally {
      _isLoadingLocation.value = false;
    }
  }

  Future<void> _resetMapBearing() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    try {
      await mapboxMap.setCamera(CameraOptions(bearing: 0));
    } catch (e) {
      debugPrint('Compass reset error: $e');
    }
  }

  // ── Harita içi bildirim (toast) ────────────────────────────────────────────
  // SnackBar kullanılmıyor: harita sekmesi iç içe Scaffold + extendBody
  // kombinasyonunda floating SnackBar alt menüden kopuk, ekranın ortasına
  // yakın beliriyordu. Bu toast her zaman alt menünün hemen üstüne çizilir.
  OverlayEntry? _toastEntry;
  Timer? _toastTimer;

  void _showSnackBar(String message) {
    if (!mounted) return;
    _toastTimer?.cancel();
    _toastEntry?.remove();
    _toastEntry = null;

    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    // Alt navigasyon barının gerçek yüksekliği (bottom_bar.dart navBarHeight
    // ile aynı formül) — extendBody yüzünden safe-area'dan okunamıyor.
    final scale = (media.size.width / 390).clamp(0.85, 1.2);
    final navBarHeight = (50.0 * scale) +
        (media.viewPadding.bottom > 0 ? media.viewPadding.bottom : 14.0);

    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 16,
        right: 16,
        bottom: navBarHeight + 12,
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 16),
                child: child,
              ),
            ),
            child: Material(
              color: theme.colorScheme.inverseSurface,
              borderRadius: BorderRadius.circular(12),
              elevation: 6,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onInverseSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _toastEntry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      entry.remove();
      if (_toastEntry == entry) _toastEntry = null;
    });
  }

  // ── Motorcycle puck ─────────────────────────────────────────────────────────

  /// Kullanıcının konum puck'ı için motor görseli.
  ///
  /// Öncelik sırası: kullanıcının backend kataloğundan seçtiği varyant →
  /// gömülü asset → Material `two_wheeler` glyph'i.
  /// Görsel yukarı (kuzey) bakmalı — Mapbox heading'e göre döndürür.
  static const String _motorPuckAsset = 'assets/icons/ic_motor_puck.png';

  /// Ayarlar sheet'inde seçili varyantın adını göstermek için tutulur.
  PuckSkin? _selectedPuckSkin;

  /// 3D modelin haritadaki büyüklüğü. Modeller uzun kenarı 1 birim olacak
  /// şekilde normalize edildiği için bu değer doğrudan "piksel" gibi okunur
  /// (ModelScaleMode.VIEWPORT). Backend skin başına override edebilir.
  static const double _defaultPuckModelScale = 50;

  Future<void> _setupMotorcyclePuck() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    try {
      // Seçili varyantı katalogdan (offline'da son seçimden) al.
      final skin = _selectedPuckSkin ?? await sl<PuckSkinRepository>().getSelectedSkin();
      if (skin != null && mounted && _selectedPuckSkin?.key != skin.key) {
        setState(() => _selectedPuckSkin = skin);
      }

      final modelUrl = skin?.modelUrl;
      final locationPuck = (modelUrl != null && modelUrl.isNotEmpty)
          ? await _buildModelPuck(modelUrl, skin!.modelScale)
          : await _build2DPuck(skin);

      if (locationPuck == null) return;

      await mapboxMap.location.updateSettings(
        LocationComponentSettings(
          enabled: true,
          pulsingEnabled: false,
          showAccuracyRing: false,
          // Cihaz pusulası ile motor ikonu telefonun baktığı yöne döner.
          puckBearingEnabled: true,
          puckBearing: PuckBearing.HEADING,
          locationPuck: locationPuck,
        ),
      );
    } catch (e) {
      debugPrint('Motorcycle puck error: $e');
    }
  }

  /// glTF model puck'ı. Mapbox modeli `modelUri`'den kendisi indirir, byte
  /// yüklemesine gerek yoktur.
  Future<LocationPuck> _buildModelPuck(String modelUrl, double? modelScale) async {
    final scale = modelScale ?? _defaultPuckModelScale;

    return LocationPuck(
      locationPuck3D: LocationPuck3D(
        modelUri: modelUrl,
        modelScale: [scale, scale, scale],
        // Modeller uzun kenarı 1 birim olacak şekilde normalize edildiğinden
        // ekranda sabit boyutta kalması için VIEWPORT kullanılıyor; MAP modunda
        // uzaklaşınca puck kaybolurdu.
        modelScaleMode: ModelScaleMode.VIEWPORT,
        modelRotation: [0, 0, 0],
        // Gölge düşük seviye cihazlarda kare düşürüyor.
        modelCastShadows: false,
        modelReceiveShadows: false,
      ),
    );
  }

  /// Klasik 2D puck — modeli olmayan varyantlar ve tüm fallback yolları için.
  Future<LocationPuck?> _build2DPuck(PuckSkin? skin) async {
    final puckBytes = await _loadPuckBytes(skin);
    if (puckBytes == null) return null;

    // Şeffaf topImage → Mapbox'ın varsayılan mavi noktasını gizler.
    final transparent = await _transparentPng();

    return LocationPuck(
      locationPuck2D: LocationPuck2D(
        // bearingImage → heading'e göre döner; topImage şeffaf → mavi nokta yok.
        bearingImage: puckBytes,
        topImage: transparent,
      ),
    );
  }

  // Puck görselinin en uzun kenarı bu piksele küçültülür (kaynak ne olursa olsun
  // orantılı kalır). Çok büyük/küçük gelirse bu değeri değiştir.
  static const int _puckTargetPx = 120;

  Future<Uint8List?> _loadPuckBytes(PuckSkin? skin) async {
    // 1) Kullanıcının seçtiği varyantın görseli — indirilen dosya cache'lenir.
    try {
      if (skin != null && skin.imageUrl.isNotEmpty) {
        final remoteBytes = await sl<PuckSkinRepository>().loadPuckBytes(
          skin.imageUrl,
        );
        if (remoteBytes != null) {
          return await _resizePng(remoteBytes, _puckTargetPx);
        }
      }
    } catch (e) {
      debugPrint('Puck skin yüklenemedi, asset kullanılıyor: $e');
    }

    // 2) Gömülü asset — tasarım motor görseli (PNG, şeffaf, yukarı bakan).
    try {
      final data = await rootBundle.load(_motorPuckAsset);
      final raw = data.buffer.asUint8List();
      return await _resizePng(raw, _puckTargetPx);
    } catch (_) {
      // Asset henüz eklenmemiş — glyph fallback'e düş.
    }
    // 3) Son çare: Material two_wheeler glyph'ini PNG bitmap'e çiz.
    try {
      const size = 72.0;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));
      final textPainter = TextPainter(textDirection: ui.TextDirection.ltr)
        ..text = TextSpan(
          text: String.fromCharCode(Icons.two_wheeler.codePoint),
          style: TextStyle(
            inherit: false,
            color: const Color(0xFF1565C0),
            fontSize: size * 0.85,
            fontFamily: Icons.two_wheeler.fontFamily,
          ),
        )
        ..layout();
      textPainter.paint(
        canvas,
        Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(size.toInt(), size.toInt());
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Puck glyph fallback error: $e');
      return null;
    }
  }

  /// Tamamen şeffaf küçük PNG — varsayılan puck noktasını gizlemek için.
  Future<Uint8List> _transparentPng() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder, const Rect.fromLTWH(0, 0, 4, 4));
    final picture = recorder.endRecording();
    final image = await picture.toImage(4, 4);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData!.buffer.asUint8List();
  }

  /// PNG byte'larını en uzun kenar [maxSide] olacak şekilde orantılı küçültür.
  Future<Uint8List> _resizePng(Uint8List src, int maxSide) async {
    final codec = await ui.instantiateImageCodec(src);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final w = image.width;
    final h = image.height;
    final longest = w > h ? w : h;
    if (longest <= maxSide) {
      image.dispose();
      return src; // zaten yeterince küçük
    }
    final scale = maxSide / longest;
    final targetW = (w * scale).round();
    final targetH = (h * scale).round();
    image.dispose();

    final scaledCodec = await ui.instantiateImageCodec(
      src,
      targetWidth: targetW,
      targetHeight: targetH,
    );
    final scaledFrame = await scaledCodec.getNextFrame();
    final scaledImage = scaledFrame.image;
    final byteData = await scaledImage.toByteData(
      format: ui.ImageByteFormat.png,
    );
    scaledImage.dispose();
    return byteData?.buffer.asUint8List() ?? src;
  }

  // ── Navigation / Recording ──────────────────────────────────────────────────

  void _startRecordingSubscription(MapBloc bloc) {
    if (_recordingSub != null) return;
    _trailPoints.clear();
    // Navigasyon başlar başlamaz haritayı kullanıcının konumuna kilitle —
    // ilk GPS noktası gelene kadar beklemeden hemen yakınlaş + eğ.
    unawaited(_lockCameraToCurrentLocation());
    _recordingSub = bloc.recordingStream.listen((point) {
      if (!mounted) return;
      final mapPoint = Point(
        coordinates: Position(point.longitude, point.latitude),
      );
      _trailPoints.add(mapPoint);
      _updateTrailPolyline();
      _followCamera(mapPoint);
      _tryAdvanceStep(bloc, mapPoint);
      setState(() {
        _currentSpeedKmh = point.speedKmh;
      });
    });
  }

  void _tryAdvanceStep(MapBloc bloc, Point userPoint) {
    final state = bloc.state;
    if (!state.isNavigating || state.routeOptions.isEmpty) return;
    final route = state.routeOptions[state.selectedRouteIndex];
    final stepIdx = state.selectedStepIndex ?? 0;
    if (stepIdx >= route.steps.length - 1) return;

    final currentStep = route.steps[stepIdx];
    final maneuver = currentStep.maneuverLocation;
    if (maneuver == null) return;

    final dist = RouteGeometry.distanceMeters(userPoint, maneuver);
    if (dist < 40) {
      bloc.add(MapRouteStepSelected(stepIdx + 1));
    }
  }

  double? _computeBearing() {
    if (_trailPoints.length < 2) return null;
    final prev = _trailPoints[_trailPoints.length - 2].coordinates;
    final curr = _trailPoints.last.coordinates;
    final dLon = ((curr.lng ?? 0) - (prev.lng ?? 0)) * math.pi / 180;
    final lat1 = (prev.lat ?? 0) * math.pi / 180;
    final lat2 = (curr.lat ?? 0) * math.pi / 180;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  void _stopRecordingSubscription() {
    _recordingSub?.cancel();
    _recordingSub = null;
    _trailPoints.clear();
    _clearTrailPolyline();
    if (mounted) setState(() { _currentSpeedKmh = null; });
  }

  Future<void> _lockCameraToCurrentLocation() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    try {
      final pos = await geo.Geolocator.getCurrentPosition();
      if (!mounted) return;
      final center = Point(
        coordinates: Position(pos.longitude, pos.latitude),
      );
      await mapboxMap.flyTo(
        CameraOptions(
          center: center,
          zoom: 17.0,
          pitch: 60.0,
          bearing: pos.heading >= 0 ? pos.heading : null,
        ),
        MapAnimationOptions(duration: 1000, startDelay: 0),
      );
    } catch (_) {}
  }

  Future<void> _followCamera(Point center) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    try {
      final bearing = _computeBearing();
      await mapboxMap.flyTo(
        CameraOptions(
          center: center,
          zoom: 17.0,
          pitch: 60.0,
          bearing: bearing,
        ),
        MapAnimationOptions(duration: 800, startDelay: 0),
      );
    } catch (_) {}
  }

  Future<void> _updateTrailPolyline() async {
    final manager = _trailLineManager;
    if (manager == null || _trailPoints.length < 2) return;
    try {
      if (_trailAnnotation != null) {
        await manager.delete(_trailAnnotation!);
        _trailAnnotation = null;
      }
      _trailAnnotation = await manager.create(
        PolylineAnnotationOptions(
          geometry: LineString.fromPoints(points: List.from(_trailPoints)),
          lineColor: const Color(0xFFFF6B35).toARGB32(),
          lineWidth: 4.0,
          lineOpacity: 0.9,
          lineSortKey: 5,
        ),
      );
    } catch (_) {}
  }

  Future<void> _clearTrailPolyline() async {
    try {
      await _trailLineManager?.deleteAll();
      _trailAnnotation = null;
    } catch (_) {}
  }

  Widget _buildSpeedBadge(ThemeData theme) {
    final speed = _currentSpeedKmh;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            speed != null ? speed.toStringAsFixed(0) : '0',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
              height: 1.0,
            ),
          ),
          Text(
            'km/h',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveShareBadge(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF2193b0).withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF2193b0),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            AppLocalizations.of(context)!.liveBroadcast,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkRideRecovery() async {
    if (!mounted) return;
    // await'lerden önce yakalanır — sonrasında context'ten okumak
    // use_build_context_synchronously ihlali olurdu.
    final l10n = AppLocalizations.of(context)!;
    final service = sl<RideRecordingService>();
    final recovered = await service.recoverIfNeeded();
    if (!mounted || recovered == null) return;

    final save = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx)!.unfinishedRideTitle),
        content: Text(
          AppLocalizations.of(
            ctx,
          )!.unfinishedRideMessage(recovered.distanceFormatted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(ctx)!.ignore),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppLocalizations.of(ctx)!.save),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (save == true) {
      try {
        final repo = sl<RideRepository>();
        await repo.createRide(recovered);
        await service.discardRecovery();
        _showSnackBar(l10n.rideSaved);
      } catch (_) {
        _showSnackBar(l10n.rideSaveFailed);
      }
    } else {
      await service.discardRecovery();
    }
  }

  String _resolveMapErrorMessage(String key, AppLocalizations l10n) {
    switch (key) {
      case 'map_error_search_failed':
        return l10n.map_error_search_failed;
      case 'map_error_location_not_found':
        return l10n.map_error_location_not_found;
      case 'map_error_configuration':
        return l10n.map_error_configuration;
      case 'map_error_unauthorized':
        return l10n.map_error_unauthorized;
      case 'map_error_rate_limited':
        return l10n.map_error_rate_limited;
      case 'map_error_network':
        return l10n.map_error_network;
      case 'map_error_invalid_response':
        return l10n.map_error_invalid_response;
      case 'map_error_unknown':
        return l10n.map_error_unknown;
      case 'map_error_select_start_end':
        return l10n.map_error_select_start_end;
      case 'map_error_suggestions_failed':
        return l10n.map_error_suggestions_failed;
      case 'map_error_route_fetch_failed':
        return l10n.map_error_route_fetch_failed;
      case 'map_error_route_not_found':
        return l10n.map_error_route_not_found;
      case 'map_error_create_route_first':
        return l10n.map_error_create_route_first;
      case 'map_error_location_unavailable':
        return l10n.map_error_location_unavailable;
      default:
        return key;
    }
  }

  void _onMapSettingsPressed() {
    MapSettingsSheet.show(
      context,
      currentType: _mapStyleType,
      onTypeSelected: (type) => unawaited(_applyMapStyleType(type)),
      isDarkMode: _isDarkMode(),
      onDarkModeChanged: _setDarkMode,
      puckSection: _buildPuckSection(),
      liveShareSection: _buildLiveShareSection(),
    );
  }

  Widget _buildPuckSection() {
    return Builder(
      builder: (rowContext) => PuckSkinOption(
        selectedName: _selectedPuckSkin?.name,
        onTap: () {
          Navigator.of(rowContext).maybePop();
          unawaited(_openPuckSkinPicker());
        },
      ),
    );
  }

  Future<void> _openPuckSkinPicker() async {
    final selected = await PuckSkinPickerSheet.show(
      context,
      repository: sl<PuckSkinRepository>(),
    );

    if (selected == null || !mounted) return;

    setState(() => _selectedPuckSkin = selected);

    // Yeni görseli haritaya hemen uygula.
    await _setupMotorcyclePuck();
  }

  Widget _buildLiveShareSection() {
    return AnimatedBuilder(
      animation: _liveShare,
      builder: (rowContext, _) {
        final isSharing = _liveShare.isSharing;
        return LiveShareOption(
          isSharing: isSharing,
          onTap: () {
            Navigator.of(rowContext).maybePop();
            unawaited(_toggleLiveShare());
          },
        );
      },
    );
  }

  /// "Canlı konumumu paylaş" — premium (Plus+). Aktifse durdurur; değilse
  /// tier kontrolü yapıp başlatır ve `helmove://track/{token}` linkini
  /// paylaşım sheet'iyle gönderir.
  Future<void> _toggleLiveShare() async {
    final l10n = AppLocalizations.of(context)!;
    if (_liveShare.isSharing) {
      await _liveShare.stop();
      if (mounted) _showSnackBar(l10n.liveShareStopped);
      return;
    }

    final tier = context.read<AuthProvider>().currentUser?.tier ?? UserTier.free;
    if (!TierLimits.canShareLiveLocation(tier)) {
      if (!mounted) return;
      TierUpsellSheet.show(
        context,
        requiredTier: UserTier.plus,
        featureTitle: AppLocalizations.of(context)!.liveSharePlusOnlyTitle,
        featureDescription: AppLocalizations.of(
          context,
        )!.liveSharePlusOnlyMessage,
        icon: Icons.share_location_rounded,
        feature: AppFeature.liveLocationSharing,
      );
      return;
    }

    await ensureCommunicationRuntimeStarted();
    final ok = await _liveShare.start();
    if (!mounted) return;
    if (ok) {
      final link = _liveShare.shareLink;
      if (link != null) {
        unawaited(
          share_plus.SharePlus.instance.share(
            share_plus.ShareParams(uri: Uri.parse(link)),
          ),
        );
      }
      _showSnackBar(l10n.liveShareStarted);
    } else {
      _showSnackBar(l10n.liveShareStartFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context) {
    final theme = Theme.of(context);
    final topSafe = MediaQuery.viewPaddingOf(context).top;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _isPlanning ? _buildUseRouteFab() : null,
      body: BlocConsumer<MapBloc, MapState>(
        listenWhen: (previous, current) =>
            previous.status != current.status ||
            previous.startPoint != current.startPoint ||
            previous.endPoint != current.endPoint ||
            previous.routeOptions != current.routeOptions ||
            previous.selectedRouteIndex != current.selectedRouteIndex ||
            previous.selectedStepIndex != current.selectedStepIndex ||
            previous.routePois != current.routePois ||
            previous.selectedPoiIndex != current.selectedPoiIndex ||
            previous.isNavigating != current.isNavigating ||
            previous.isFreeRiding != current.isFreeRiding ||
            previous.rideSaved != current.rideSaved ||
            previous.navigationDecision != current.navigationDecision,
        listener: (context, state) {
          if (state.navigationDecision != null) {
            unawaited(_askNavigationTarget(state.navigationDecision!));
          }

          if (state.rideSaved != null) {
            final savedRide = state.lastSavedRide;
            if (state.rideSaved! && savedRide != null && savedRide.id != null) {
              // Kayıt başarılı → sürüş özeti: Instagram kartı veya feed'e rota.
              // (Eski 6 saniyelik snackbar kolayca kaçırılıyordu.)
              final sharedMessage =
                  AppLocalizations.of(context)!.routeSharedSuccess;
              unawaited(
                RideSummarySheet.show(
                  context,
                  ride: savedRide,
                  onShareToFeed: () async {
                    if (!mounted) return;
                    final route = await ShareRouteSheet.show(
                      context,
                      ride: savedRide,
                    );
                    if (route != null && mounted) {
                      _showSnackBar(sharedMessage);
                    }
                  },
                ),
              );
            } else {
              _showSnackBar(
                state.rideSaved!
                    ? AppLocalizations.of(context)!.rideSaved
                    : AppLocalizations.of(context)!.rideSaveFailed,
              );
            }
            context.read<MapBloc>().add(MapRideSaveAcknowledged());
          }

          if (state.status == MapStatus.error && state.error != null) {
            final l10n = AppLocalizations.of(context)!;
            _showSnackBar(_resolveMapErrorMessage(state.error!, l10n));
          }

          _updateMarkers(state.startPoint?.point, state.endPoint?.point);
          _renderRoutes(state.routeOptions, state.selectedRouteIndex);
          // Grup rotası routing state'ine yüklendiyse aynı yol hem gerçek rota
          // hem dekoratif mor çizgi olarak iki kez çizilir — mor katmanı
          // yeniden değerlendir (bkz. _renderSharedRoute).
          unawaited(_renderSharedRoute());

          if (state.routeOptions.isNotEmpty) {
            final activeRoute = state.routeOptions[state.selectedRouteIndex];
            final activeRouteKey = _routeSignature(activeRoute);
            final routeChanged = _lastActiveRouteKey != activeRouteKey;

            if (routeChanged) {
              _lastActiveRouteKey = activeRouteKey;
              if (!state.isNavigating) _fitCameraToRoute(activeRoute);
              _scheduleRouteCache(activeRoute);
              _scheduleRoutePoiScan(activeRoute);
            }

            _renderStepHighlight(activeRoute, state.selectedStepIndex);
          } else {
            final tileStore = _tileStore;
            if (tileStore != null) {
              unawaited(_clearOldCache(tileStore));
            }
            _renderStepHighlight(null, null);
            _lastPoiSignature = null;
            _lastActiveRouteKey = null;
          }

          _updatePoiMarkers(
            state.routePois,
            selectedIndex: state.selectedPoiIndex,
          );

          if (state.selectedPoiIndex != null &&
              state.selectedPoiIndex! >= 0 &&
              state.selectedPoiIndex! < state.routePois.length) {
            _focusOnPoi(state.routePois[state.selectedPoiIndex!]);
          }

          // Trail çizimi hem navigasyonda hem serbest sürüş kaydında aktif.
          if (state.isNavigating || state.isFreeRiding) {
            _startRecordingSubscription(context.read<MapBloc>());
          } else {
            _stopRecordingSubscription();
          }
        },
        buildWhen: (previous, current) =>
            previous.isNavigating != current.isNavigating ||
            previous.isFreeRiding != current.isFreeRiding ||
            previous.isRerouting != current.isRerouting,
        builder: (context, state) {
          final isNavigating = state.isNavigating;
          final isFreeRiding = state.isFreeRiding;
          final isRerouting = state.isRerouting;
          return Stack(
            children: [
              Positioned.fill(
                child: _initialCameraReady
                    ? MapWidget(
                        key: const ValueKey('mapWidget'),
                        styleUri: _initialStyleUri,
                        androidHostingMode:
                            AndroidPlatformViewHostingMode.TLHC_VD,
                        cameraOptions: _lastCamera ?? _initialCamera!,
                        onMapCreated: _onMapCreated,
                        onMapLoadedListener: _onMapLoaded,
                        onStyleLoadedListener: _onStyleLoaded,
                        onCameraChangeListener: _onCameraChanged,
                        onMapIdleListener: _onMapIdle,
                        onTapListener: _onMapTap,
                        onLongTapListener: _onMapLongTap,
                      )
                    : Container(
                        color: const Color(0xFF1A1A1A),
                        child: const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
              ),

              if (!isNavigating)
                Positioned(
                  right: _fabRightPadding,
                  top: topSafe + 12 + 52 + 16,
                  child: _buildMapControls(theme, isFreeRiding: isFreeRiding),
                ),

              if (!isNavigating)
                Positioned(
                  left: 16,
                  right: 16,
                  top: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: MapSearchBar(),
                    ),
                  ),
                ),

              if (!isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MediaQuery.removeViewInsets(
                    context: context,
                    removeBottom: true,
                    child: RoutePoiPanel(
                      bottomBarHeight: _getBottomBarHeight(context),
                    ),
                  ),
                ),

              if (!isNavigating && _liveRide.isActive)
                Positioned(
                  left: 16,
                  top: topSafe + 12 + 52 + 16,
                  child: _buildLiveRidePanel(theme, context),
                ),

              // Gezinti modu paneli — live ride aktifken roaming askıda
              // olduğundan iki panel çakışmaz.
              if (AppFeatureFlags.showRoamingMode &&
                  !isNavigating &&
                  !_isPlanning &&
                  _roaming.isActive &&
                  !_liveRide.isActive)
                Positioned(
                  left: 16,
                  top: topSafe + 12 + 52 + 16,
                  child: RoamModePanel(controller: _roaming),
                ),

              // Canlı konum paylaşımı rozeti — live ride/roam paneliyle aynı
              // köşeyi paylaştığından yalnızca ikisi de kapalıyken gösterilir.
              if (!isNavigating &&
                  _liveShare.isSharing &&
                  !_liveRide.isActive &&
                  !(AppFeatureFlags.showRoamingMode && _roaming.isActive))
                Positioned(
                  left: 16,
                  top: topSafe + 12 + 52 + 16,
                  child: _buildLiveShareBadge(theme),
                ),

              if (_currentSpeedKmh != null && !isNavigating)
                Positioned(
                  right: _fabRightPadding + 4,
                  bottom: _getBottomBarHeight(context) + 160,
                  child: _buildSpeedBadge(theme),
                ),

              // Rotadan sapma sonrası yeniden hesaplama göstergesi.
              // SnackBar kullanılmıyor: navigasyonda alt paneli kapatır.
              if (isRerouting)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topSafe + 12,
                  child: Center(child: _buildReroutingBanner(theme, context)),
                ),

              // Serbest sürüş kaydı HUD'u (kayıt göstergesi + durdur).
              if (isFreeRiding && !isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topSafe + 12 + 52 + 16,
                  child: Center(child: _buildFreeRideHud(theme, context)),
                ),

              if (!isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MediaQuery.removeViewInsets(
                    context: context,
                    removeBottom: true,
                    child: MapBottomSheet(
                      bottomBarHeight: _getBottomBarHeight(context),
                      planningMode: _isPlanning,
                    ),
                  ),
                ),

              if (isNavigating)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: const NavigationTopHud(),
                ),

              // Discord tarzı "kim konuşuyor" — manevra kartının altında.
              if (isNavigating)
                Positioned(
                  top: MediaQuery.viewPaddingOf(context).top + 100,
                  left: 16,
                  right: 16,
                  child: const NavigationSpeakingIndicator(),
                ),

              if (isNavigating)
                Positioned(
                  right: _fabRightPadding,
                  bottom: MediaQuery.paddingOf(context).bottom + 150,
                  child: _buildRecenterButton(theme),
                ),

              if (isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NavigationBottomHud(
                    currentSpeedKmh: _currentSpeedKmh,
                  ),
                ),

              // Planlama modu: sol üstte kapat (sonuç döndürmeden geri).
              if (_isPlanning)
                Positioned(
                  left: 16,
                  top: topSafe + 12 + 52 + 16,
                  child: _buildPlannerCloseButton(theme),
                ),

              // Dışarıdan yüklenmiş rota: "bu geçici" bağlam şeridi + temizle.
              // Navigasyon başlayınca gizlenir (rota artık aktif sürüşün parçası).
              if (_preloadedRouteLabel != null &&
                  state.isRouteActive &&
                  !isNavigating)
                Positioned(
                  left: 16,
                  // Sağ üstteki harita kontrol sütununun soluna hizalan.
                  right: 72,
                  top: topSafe + 12 + 52 + 16,
                  child: _buildPreloadedRouteBanner(theme),
                ),

              // Özgür Sürüş "hazır ol" geri sayımı — kayıt başlamadan önce.
              if (_freeRideCountdown != null)
                Positioned.fill(
                  child: _buildFreeRideCountdownOverlay(theme),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Kullanıcı rotanın başlangıcından uzaktayken "Başlat"a bastı — buluşma
  /// noktasına mı gidilecek, rotaya buradan mı katılınacak diye sorar.
  ///
  /// Sinyal dialog AÇILMADAN önce temizlenir; aksi halde araya giren bir
  /// rebuild ikinci bir dialog açabilir.
  Future<void> _askNavigationTarget(NavigationDecisionRequest request) async {
    if (!mounted) return;
    final bloc = context.read<MapBloc>();
    bloc.add(MapNavigationDecisionAcknowledged());

    final l10n = AppLocalizations.of(context)!;
    final km = request.distanceToStartMeters / 1000;
    final distanceLabel = km >= 1
        ? '${km.toStringAsFixed(1)} km'
        : '${request.distanceToStartMeters.round()} m';

    final choice = await showDialog<NavigationTarget>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.map_nav_target_title),
        content: Text(l10n.map_nav_target_message(distanceLabel)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(NavigationTarget.routeEnd),
            child: Text(l10n.map_nav_target_join_here),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(NavigationTarget.routeStart),
            child: Text(l10n.map_nav_target_go_to_start),
          ),
        ],
      ),
    );

    if (choice != null && mounted) {
      bloc.add(MapStartNavigationPressed(target: choice));
    }
  }

  /// Rotadan sapıldığında gösterilen "yeniden hesaplanıyor" şeridi.
  Widget _buildReroutingBanner(ThemeData theme, BuildContext context) {
    final cs = theme.colorScheme;
    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      elevation: 6,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              AppLocalizations.of(context)!.map_rerouting,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dışarıdan (grup turu / Rotalarım) yüklenen rotanın bağlam şeridi.
  /// Rotanın nereden geldiğini söyler ve tek dokunuşla temizlenmesini sağlar —
  /// böylece rota haritada "sahipsiz" biçimde asılı kalmaz.
  Widget _buildPreloadedRouteBanner(ThemeData theme) {
    final cs = theme.colorScheme;
    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(14),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        child: Row(
          children: [
            Icon(Icons.route_rounded, size: 18, color: cs.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppLocalizations.of(
                  context,
                )!.routeLabelSuffix(_preloadedRouteLabel!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            IconButton(
              onPressed: _clearPreloadedRoute,
              icon: const Icon(Icons.close_rounded, size: 18),
              tooltip: AppLocalizations.of(context)!.clearRoute,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  /// Özgür Sürüş başlamadan önceki tam ekran "hazır ol" geri sayımı.
  /// AbsorbPointer ile alttaki haritaya dokunmayı engeller; sayı değişimini
  /// AnimatedSwitcher ile yumuşatır.
  Widget _buildFreeRideCountdownOverlay(ThemeData theme) {
    final n = _freeRideCountdown!;
    final label = n > 0 ? '$n' : 'GO';
    return AbsorbPointer(
      child: Container(
        color: Colors.black.withValues(alpha: 0.55),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween<double>(begin: 0.6, end: 1.0).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Text(
                label,
                key: ValueKey<int>(n),
                style: TextStyle(
                  fontSize: n > 0 ? 120 : 96,
                  fontWeight: FontWeight.w900,
                  color: n > 0 ? Colors.white : Colors.greenAccent,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              n > 0
                  ? AppLocalizations.of(context)!.getReady
                  : AppLocalizations.of(context)!.rideSafe,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Serbest sürüş kayıt göstergesi: kırmızı nokta + anlık hız + durdur.
  Widget _buildFreeRideHud(ThemeData theme, BuildContext context) {
    final cs = theme.colorScheme;
    final speed = _currentSpeedKmh;
    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      elevation: 6,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              speed != null
                  ? AppLocalizations.of(context)!.recordingRouteWithSpeed(
                      speed.toStringAsFixed(0),
                      AppLocalizations.of(context)!.speedUnitKmh,
                    )
                  : AppLocalizations.of(context)!.recordingRoute,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            TextButton.icon(
              onPressed: () =>
                  context.read<MapBloc>().add(MapStopFreeRide()),
              icon: const Icon(Icons.stop_circle_rounded, size: 20),
              label: Text(AppLocalizations.of(context)!.finishAction),
              style: TextButton.styleFrom(
                foregroundColor: cs.error,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveRidePanel(ThemeData theme, BuildContext context) {
    final cs = theme.colorScheme;
    final riderCount = _liveRide.riders.length;
    final sharing = _liveRide.isSharingLocation;
    final showPublish = _liveRide.isOrganizer;

    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      elevation: 6,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.groups_rounded, size: 20, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(
                    '$riderCount',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            // Konum paylaşımı toggle (opt-out)
            IconButton(
              tooltip: sharing
                  ? AppLocalizations.of(context)!.locationSharingOn
                  : AppLocalizations.of(context)!.locationSharingOff,
              onPressed: () => _liveRide.setSharing(!sharing),
              icon: Icon(
                sharing
                    ? Icons.location_on_rounded
                    : Icons.location_off_rounded,
                color: sharing ? cs.primary : cs.error,
              ),
            ),
            if (showPublish)
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 4),
                child: TextButton.icon(
                  onPressed: () => _publishRouteToGroup(context),
                  icon: const Icon(Icons.alt_route_rounded, size: 18),
                  label: Text(AppLocalizations.of(context)!.shareRouteTitle),
                  style: TextButton.styleFrom(
                    foregroundColor: cs.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _publishRouteToGroup(BuildContext context) async {
    final mapState = context.read<MapBloc>().state;
    if (mapState.routeOptions.isEmpty) {
      _showSnackBar(AppLocalizations.of(context)!.createRouteFirst);
      return;
    }
    final route = mapState.routeOptions[mapState.selectedRouteIndex];
    final points = route.geometry.coordinates
        .map((p) => Point(coordinates: p))
        .toList();
    final l10n = AppLocalizations.of(context)!;
    if (points.length < 2) {
      _showSnackBar(l10n.routeInvalid);
      return;
    }
    final encoded = PolylineCodec.encode(points);
    final ok = await _liveRide.publishRoute(
      geometry: encoded,
      profile: 'driving',
      distanceMeters: route.distanceMeters,
      durationSeconds: route.durationSeconds.round(),
    );
    if (!mounted) return;
    _showSnackBar(ok ? l10n.routeSentToGroup : l10n.routeSendFailed);
  }

  // ── Rota planlama modu (grup sürüşü oluşturma) ──────────────────────────────

  /// Planlayıcı açılırken verilen başlangıç/hedef varsa rotayı yükle.
  void _dispatchPlannerRoute() {
    if (!mounted) return;
    final args = widget.plannerArgs;
    final start = args?.start;
    final end = args?.end;
    if (start == null || end == null) return;
    final bloc = context.read<MapBloc>();
    bloc.add(MapClearRoutingRequested());
    bloc.add(MapSharedRouteLoaded(start: start, end: end, stops: args!.stops));
  }

  /// "Bu rotayı kullan" — seçili rotayı [RoutePlanResult] olarak döndür.
  void _confirmRoutePlan() {
    final mapState = context.read<MapBloc>().state;
    final start = mapState.startPoint;
    final end = mapState.endPoint;
    if (start == null || end == null || mapState.routeOptions.isEmpty) {
      _showSnackBar(
        AppLocalizations.of(context)!.selectStartAndDestinationFirst,
      );
      return;
    }
    final route = mapState.routeOptions[mapState.selectedRouteIndex];
    final points = route.geometry.coordinates
        .map((p) => Point(coordinates: p))
        .toList();
    if (points.length < 2) {
      _showSnackBar(AppLocalizations.of(context)!.routeInvalid);
      return;
    }
    final result = RoutePlanResult(
      startLat: start.point.coordinates.lat.toDouble(),
      startLng: start.point.coordinates.lng.toDouble(),
      startLabel: start.label,
      endLat: end.point.coordinates.lat.toDouble(),
      endLng: end.point.coordinates.lng.toDouble(),
      endLabel: end.label,
      stops: mapState.stops
          .map(
            (s) => RoutePlanStop(
              lat: s.point.coordinates.lat.toDouble(),
              lng: s.point.coordinates.lng.toDouble(),
              label: s.label,
            ),
          )
          .toList(),
      routeGeometry: PolylineCodec.encode(points),
      distanceMeters: route.distanceMeters,
      durationSeconds: route.durationSeconds.round(),
      profile: 'driving',
    );
    Navigator.of(context).pop(result);
  }

  Widget _buildUseRouteFab() {
    return BlocBuilder<MapBloc, MapState>(
      buildWhen: (p, c) =>
          p.routeOptions != c.routeOptions ||
          p.startPoint != c.startPoint ||
          p.endPoint != c.endPoint,
      builder: (context, state) {
        final ready = state.routeOptions.isNotEmpty &&
            state.startPoint != null &&
            state.endPoint != null;
        return FloatingActionButton.extended(
          onPressed: ready ? _confirmRoutePlan : null,
          icon: const Icon(Icons.check_rounded),
          label: Text(
            ready
                ? AppLocalizations.of(context)!.useThisRoute
                : AppLocalizations.of(context)!.selectRoute,
          ),
        );
      },
    );
  }

  Widget _buildPlannerCloseButton(ThemeData theme) {
    return Material(
      color: theme.colorScheme.surface,
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.of(context).maybePop(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(Icons.close_rounded, color: theme.colorScheme.onSurface),
        ),
      ),
    );
  }

  Widget _buildMapControls(ThemeData theme, {required bool isFreeRiding}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton(
          heroTag: 'mapSettingsFab',
          mini: true,
          elevation: 6,
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onPressed: _onMapSettingsPressed,
          child: Icon(Icons.tune_rounded, color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: _fabSpacing),
        ValueListenableBuilder<bool>(
          valueListenable: _isLoadingLocation,
          builder: (context, isLoading, child) {
            return FloatingActionButton(
              heroTag: 'mapLocationFab',
              mini: true,
              elevation: 8,
              backgroundColor: theme.colorScheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onPressed: isLoading ? null : _determinePosition,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Icon(Icons.my_location, color: Colors.white),
            );
          },
        ),
        const SizedBox(height: _fabSpacing),
        FloatingActionButton(
          heroTag: 'mapCompassFab',
          mini: true,
          elevation: 6,
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onPressed: _resetMapBearing,
          child: Transform.rotate(
            angle: _compassRotation,
            child: Icon(
              Icons.explore_rounded,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        // Serbest sürüş kaydı ("start tracking"). Kayıt sürerken üstteki
        // HUD durdurmayı devraldığı için buton gizlenir; planlama modunda
        // da anlamsız olduğundan çıkarılır.
        if (!isFreeRiding && !_isPlanning) ...[
          const SizedBox(height: _fabSpacing),
          FloatingActionButton(
            heroTag: 'mapFreeRideFab',
            mini: true,
            elevation: 6,
            tooltip: AppLocalizations.of(context)!.startRecordingRide,
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onPressed: () => unawaited(_beginFreeRide()),
            child: const Icon(
              Icons.fiber_manual_record_rounded,
              color: Colors.redAccent,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRecenterButton(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: theme.colorScheme.surface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => unawaited(_lockCameraToCurrentLocation()),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Icon(
              Icons.my_location_rounded,
              color: theme.colorScheme.primary,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }

  /// Harita ayarları sheet'indeki koyu tema anahtarı. Harita + tüm app teması
  /// tek kaynaktan (ThemeProvider) yönetilir, böylece her zaman ya tamamen
  /// gündüz ya tamamen gece olur.
  void _setDarkMode(bool dark) {
    _themeProvider.setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);
  }

  double _getBottomBarHeight(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final double scale = (size.width / 390).clamp(0.85, 1.2);
    return (10.0 * scale) + (bottomPadding > 0 ? bottomPadding : 15.0);
  }
}
