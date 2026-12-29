import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart' as share_plus;
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/enums/app_feature.dart';
import 'package:helmove/core/utils/app_logger.dart';
import 'package:helmove/core/services/deep_link_store.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/utils/tier_limits.dart';
import 'package:helmove/core/widgets/tier_upsell_sheet.dart';
import '../../config/mapbox_config.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/repositories/puck_skin_repository.dart';
import '../controllers/map_annotation_controller.dart';
import '../controllers/map_camera_controller.dart';
import '../controllers/map_feature_picker.dart';
import '../controllers/map_offline_cache_controller.dart';
import '../controllers/map_puck_controller.dart';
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
import '../widgets/overlays/map_controls_overlay.dart';
import '../widgets/overlays/map_free_ride_hud.dart';
import '../widgets/overlays/map_live_badges.dart';
import '../widgets/overlays/map_toast.dart';
import '../../../ride_history/domain/entities/ride_entity.dart';
import '../../../ride_history/domain/repositories/ride_repository.dart';
import '../../../ride_history/domain/services/ride_recording_service.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/polyline_codec.dart';
import '../../../../core/utils/route_geometry.dart';
import '../../../group_ride/presentation/live_ride/live_ride_controller.dart';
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
  static const int _prefetchLowResDelta = 2;
  static const int _prefetchNormalDelta = 0;
  static const double _fabRightPadding = 16.0;

  MapboxMap? _mapboxMap;
  String? _lastActiveRouteKey;
  StreamSubscription<Uri>? _deepLinkSub;

  // Navigation / ride recording
  StreamSubscription<RidePoint>? _recordingSub;
  bool _isWakelockHeld = false;
  final ValueNotifier<double?> _currentSpeedKmh = ValueNotifier<double?>(null);

  // Özgür Sürüş "hazır ol" geri sayımı. null → overlay yok; 3..1 → sayı;
  // 0 → "GO". Kayıt ancak geri sayım bitince MapStartFreeRide ile başlar.
  int? _freeRideCountdown;
  bool _freeRideStarting = false;

  // Dışarıdan (grup turu rotası, Rotalarım) yüklenen rotanın etiketi.
  String? _preloadedRouteLabel;
  GoRouter? _router;

  // Modüler harita controller'ları
  final MapToastController _toast = MapToastController();
  final MapOfflineCacheController _offlineCache = MapOfflineCacheController();
  final MapPuckController _puckController = MapPuckController();
  final MapCameraController _camera = MapCameraController();
  late final MapAnnotationController _annotations = MapAnnotationController(
    liveRide: _liveRide,
    roamLayer: _roamLayer,
    isDarkMode: _isDarkMode,
    isPlanning: () => _isPlanning,
    isMounted: () => mounted,
    isDrawnAsActiveRoute: () {
      if (!mounted) return false;
      final mapState = context.read<MapBloc>().state;
      return mapState.routeCorridor.isNotEmpty && mapState.isRouteActive;
    },
  );

  // Live ride (grup canlı konum + ortak rota)
  late final LiveRideController _liveRide = sl<LiveRideController>();

  // Gezinti modu (yakındaki sürücüler)
  late final RoamingController _roaming = sl<RoamingController>();
  late final RoamingMapLayer _roamLayer = RoamingMapLayer(_roaming);

  // Canlı Konum Paylaşımı (premium) — yayıncı taraf
  late final LiveShareController _liveShare = sl<LiveShareController>();

  // Tema-bağımlı harita stili (gündüz/gece).
  late final ThemeProvider _themeProvider = sl<ThemeProvider>();
  late final String _initialStyleUri;
  String? _currentStyleUri;
  bool _styleInitialized = false;
  MapStyleType _mapStyleType = MapStyleType.modern;

  bool _isDarkMode() {
    final mode = _themeProvider.themeMode;
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return brightness == Brightness.dark;
  }

  String _resolveStyleUri() => _mapStyleType.styleUri(isDark: _isDarkMode());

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
    unawaited(_offlineCache.initTileStore());
    unawaited(_offlineCache.initStylePack(_currentStyleUri!));
    unawaited(
      _camera.resolveInitialCamera(
        isMounted: () => mounted,
        onReady: () => setState(() {}),
      ),
    );
    if (_isPlanning) {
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
      freeRideRequestNotifier.addListener(_onFreeRideRequested);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onFreeRideRequested(),
      );
      mapRoutePreloadNotifier.addListener(_onRoutePreloadRequested);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onRoutePreloadRequested(),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeUpdateMapStyle();

    if (!_isPlanning && _router == null) {
      _router = GoRouter.of(context)
        ..routerDelegate.addListener(_onRouterLocationChanged);
    }
  }

  @override
  void dispose() {
    _themeProvider.removeListener(_onThemeChanged);
    _offlineCache.dispose();
    _annotations.dispose();
    _camera.dispose();
    _toast.dispose();
    _currentSpeedKmh.dispose();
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
    if (_isWakelockHeld) {
      _isWakelockHeld = false;
      unawaited(
        WakelockPlus.disable().catchError(
          (Object e) =>
              AppLogger.warning('MapPage: wakelock disable failed: $e'),
        ),
      );
    }
    super.dispose();
  }

  // ── Serbest Sürüş & Dışarıdan Rota Yükleme ──────────────────────────────────

  void _onFreeRideRequested() {
    if (!mounted || _isPlanning) return;
    if (!freeRideRequestNotifier.value) return;
    freeRideRequestNotifier.value = false;
    unawaited(_beginFreeRide());
  }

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

  void _onRoutePreloadRequested() {
    if (!mounted || _isPlanning) return;
    final args = mapRoutePreloadNotifier.value;
    if (args == null || args.start == null || args.end == null) return;

    final bloc = context.read<MapBloc>();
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

  void _onRouterLocationChanged() {
    if (!mounted || _preloadedRouteLabel == null) return;

    final location =
        _router?.routerDelegate.currentConfiguration.uri.path ?? '';
    if (location.startsWith('/map')) return;

    final bloc = context.read<MapBloc>();
    if (bloc.state.isNavigating || bloc.state.isFreeRiding) return;

    bloc.add(MapClearRoutingRequested());
    setState(() => _preloadedRouteLabel = null);
  }

  void _clearPreloadedRoute() {
    context.read<MapBloc>().add(MapClearRoutingRequested());
    setState(() => _preloadedRouteLabel = null);
  }

  // ── Tema & Stil Yönetimi ───────────────────────────────────────────────────

  void _onThemeChanged() => _maybeUpdateMapStyle();

  void _maybeUpdateMapStyle() {
    if (!mounted) return;
    final resolved = _resolveStyleUri();
    if (resolved != _currentStyleUri) {
      _currentStyleUri = resolved;
      unawaited(_mapboxMap?.loadStyleURI(resolved) ?? Future.value());
      setState(() {});
    } else if (_mapStyleType != MapStyleType.navigation) {
      unawaited(_applyLightPreset());
    }
  }

  Future<void> _applyLightPreset() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    await _mapStyleType.applyLightPreset(mapboxMap, isDark: _isDarkMode());
    unawaited(_annotations.updateThemeColors());
  }

  Future<void> _loadMapStyleType() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = MapStyleType.fromName(prefs.getString(MapStyleType.prefsKey));
    if (saved == _mapStyleType) return;
    _mapStyleType = saved;
    _maybeUpdateMapStyle();
  }

  Future<void> _applyMapStyleType(MapStyleType type) async {
    if (type == _mapStyleType) return;
    setState(() => _mapStyleType = type);
    _maybeUpdateMapStyle();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(MapStyleType.prefsKey, type.name);
  }

  void _setDarkMode(bool dark) {
    _themeProvider.setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);
  }

  void _syncWakelock(bool active) {
    if (_isWakelockHeld == active) return;
    _isWakelockHeld = active;
    final task = active ? WakelockPlus.enable() : WakelockPlus.disable();
    unawaited(
      task.catchError(
        (Object e) =>
            AppLogger.warning('MapPage: wakelock sync($active) failed: $e'),
      ),
    );
  }

  // ── Deep Link ──────────────────────────────────────────────────────────────

  void _attachDeepLinkListener() {
    _deepLinkSub = DeepLinkStore.instance.stream.listen(_handleDeepLink);
    final pending = DeepLinkStore.instance.consume();
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleDeepLink(pending);
      });
    }
  }

  void _handleDeepLink(Uri uri) {
    if (!mounted || uri.scheme != 'helmove' || uri.host != 'share') return;

    final type = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
    if (type == 'location') {
      final lat = double.tryParse(uri.queryParameters['lat'] ?? '');
      final lng = double.tryParse(uri.queryParameters['lng'] ?? '');
      if (lat == null || lng == null) return;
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
      if (startLat == null ||
          startLng == null ||
          endLat == null ||
          endLng == null) {
        return;
      }

      final start = _buildLocation(
        startLat,
        startLng,
        label: uri.queryParameters['startLabel'],
      );
      final end = _buildLocation(
        endLat,
        endLng,
        label: uri.queryParameters['endLabel'],
      );
      final stops = _parseStops(uri.queryParameters['stops']);

      final bloc = context.read<MapBloc>();
      bloc.add(MapClearRoutingRequested());
      bloc.add(MapSharedRouteLoaded(start: start, end: end, stops: stops));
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
    if (stopsParam == null || stopsParam.trim().isEmpty) return const [];
    final stops = <LocationEntity>[];
    for (final item in stopsParam.split('|')) {
      final parts = item.split(',');
      if (parts.length != 2) continue;
      final lat = double.tryParse(parts[0]);
      final lng = double.tryParse(parts[1]);
      if (lat == null || lng == null) continue;
      stops.add(_buildLocation(lat, lng));
    }
    return stops;
  }

  // ── Mapbox Lifecycle ───────────────────────────────────────────────────────

  void _onMapCreated(MapboxMap mapboxMap) {
    _mapboxMap = mapboxMap;
    _mapboxMap?.setPrefetchZoomDelta(_prefetchLowResDelta);
    unawaited(
      _mapboxMap?.setBounds(
        CameraBoundsOptions(
          maxZoom: MapCameraController.maxZoomLevel,
          minZoom: 3.0,
        ),
      ),
    );
    unawaited(_annotations.initManagers(mapboxMap));
    _mapboxMap?.location.updateSettings(
      LocationComponentSettings(
        enabled: true,
        pulsingEnabled: false,
        showAccuracyRing: false,
      ),
    );
    _camera.updateMapPadding(context, _mapboxMap);
    unawaited(
      _mapboxMap?.compass.updateSettings(
        CompassSettings(enabled: false, visibility: false),
      ),
    );
    mapboxMap.addInteraction(
      TapInteraction.onMap(
        (gestureContext) => unawaited(_onMapTap(gestureContext)),
      ),
      interactionID: 'helmove-map-tap',
    );
    mapboxMap.addInteraction(
      LongTapInteraction.onMap(
        (gestureContext) => unawaited(_onMapLongTap(gestureContext)),
      ),
      interactionID: 'helmove-map-long-tap',
    );
  }

  void _onMapLoaded(MapLoadedEventData _) {
    _mapboxMap?.setPrefetchZoomDelta(_prefetchNormalDelta);
    if (_mapStyleType == MapStyleType.navigation) {
      unawaited(_disable3dBuildings());
    } else {
      unawaited(_applyLightPreset());
    }
    unawaited(_setupMotorcyclePuck());
    if (!_camera.didInitialGpsCenter) {
      _camera.didInitialGpsCenter = true;
      unawaited(
        _camera.centerOnCurrentLocationSilently(
          _mapboxMap,
          isMounted: () => mounted,
          onLocationCentered: _autoFillStartIfEmpty,
        ),
      );
    }
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData _) async {
    if (!_styleInitialized) {
      _styleInitialized = true;
      return;
    }
    await _annotations.initManagers(_mapboxMap);
    if (_mapStyleType == MapStyleType.navigation) {
      await _disable3dBuildings();
    } else {
      unawaited(_applyLightPreset());
    }
    await _setupMotorcyclePuck();
    _renderCurrentState();
  }

  Future<void> _setupMotorcyclePuck() => _puckController.setupMotorcyclePuck(
    _mapboxMap,
    onSkinResolved: (_) {
      if (mounted) setState(() {});
    },
  );

  void _autoFillStartIfEmpty() {
    if (!mounted) return;
    final bloc = context.read<MapBloc>();
    if (bloc.state.startPoint == null) {
      bloc.add(MapAutoFillStartFromGps());
    }
  }

  void _renderCurrentState() {
    if (!mounted) return;
    final state = context.read<MapBloc>().state;
    _annotations.updateMarkers(state.startPoint?.point, state.endPoint?.point);
    _annotations.renderRoutes(state.routeOptions, state.selectedRouteIndex);
    if (state.routeOptions.isNotEmpty) {
      _annotations.renderStepHighlight(
        state.routeOptions[state.selectedRouteIndex],
        state.selectedStepIndex,
      );
    }
    _annotations.updatePoiMarkers(
      state.routePois,
      selectedIndex: state.selectedPoiIndex,
    );
    _annotations.scheduleLiveRideRender();
  }

  Future<void> _disable3dBuildings() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    final layers = await mapboxMap.style.getStyleLayers();
    for (final layer in layers) {
      if (layer != null && layer.type == 'fill-extrusion') {
        await mapboxMap.style.removeStyleLayer(layer.id);
      }
    }
  }

  Future<void> _onMapTap(MapContentGestureContext gestureContext) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;
    context.read<MapBloc>().add(MapSelectLocation(null));

    final picked = await pickFeatureAtMapTap(mapboxMap, gestureContext.point);
    if (picked != null && mounted) {
      context.read<MapBloc>().add(
        MapSelectLocation(
          picked.location,
          preferReverseGeocode: picked.preferReverseGeocode,
          reverseGeocodeTypes: picked.reverseGeocodeTypes,
        ),
      );
    }
  }

  Future<void> _onMapLongTap(MapContentGestureContext gestureContext) async {
    if (!mounted) return;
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

  // ── Live Ride / Roaming / Live Share ───────────────────────────────────────

  void _onLiveRideChanged() {
    if (!mounted) return;
    _annotations.scheduleLiveRideRender();
    setState(() {});
  }

  void _onRoamingChanged() {
    if (!mounted) return;
    _roamLayer.scheduleRender();
    setState(() {});
  }

  void _onLiveShareChanged() {
    if (!mounted) return;
    setState(() {});
  }

  // ── Navigation / Recording ─────────────────────────────────────────────────

  void _startRecordingSubscription(MapBloc bloc) {
    if (_recordingSub != null) return;
    _annotations.trailPoints.clear();
    unawaited(
      _camera.lockCameraToCurrentLocation(
        _mapboxMap,
        isMounted: () => mounted,
      ),
    );
    _recordingSub = bloc.recordingStream.listen((point) {
      if (!mounted) return;
      final mapPoint = Point(
        coordinates: Position(point.longitude, point.latitude),
      );
      _annotations.addTrailPoint(mapPoint);
      _camera.followCamera(
        _mapboxMap,
        mapPoint,
        bearing: _annotations.computeBearing(),
      );
      _tryAdvanceStep(bloc, mapPoint);
      _currentSpeedKmh.value = point.speedKmh;
    });
  }

  void _tryAdvanceStep(MapBloc bloc, Point userPoint) {
    final state = bloc.state;
    if (!state.isNavigating || state.routeOptions.isEmpty) return;
    final route = state.routeOptions[state.selectedRouteIndex];
    final stepIdx = state.selectedStepIndex ?? 0;
    if (stepIdx >= route.steps.length - 1) return;

    final maneuver = route.steps[stepIdx].maneuverLocation;
    if (maneuver == null) return;

    if (RouteGeometry.distanceMeters(userPoint, maneuver) < 40) {
      bloc.add(MapRouteStepSelected(stepIdx + 1));
    }
  }

  void _stopRecordingSubscription() {
    _recordingSub?.cancel();
    _recordingSub = null;
    unawaited(_annotations.clearTrailPolyline());
    if (mounted) {
      _currentSpeedKmh.value = null;
    }
  }

  // ── Recovery / Settings / Live Share / Planner ─────────────────────────────

  Future<void> _checkRideRecovery() async {
    if (!mounted) return;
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
        await sl<RideRepository>().createRide(recovered);
        await service.discardRecovery();
        if (mounted) _toast.show(context, l10n.rideSaved);
      } catch (_) {
        if (mounted) _toast.show(context, l10n.rideSaveFailed);
      }
    } else {
      await service.discardRecovery();
    }
  }

  void _onMapSettingsPressed() {
    MapSettingsSheet.show(
      context,
      currentType: _mapStyleType,
      onTypeSelected: (type) => unawaited(_applyMapStyleType(type)),
      isDarkMode: _isDarkMode(),
      onDarkModeChanged: _setDarkMode,
      puckSection: Builder(
        builder: (rowContext) => PuckSkinOption(
          selectedName: _puckController.selectedSkin?.name,
          onTap: () {
            Navigator.of(rowContext).maybePop();
            unawaited(_openPuckSkinPicker());
          },
        ),
      ),
      liveShareSection: AnimatedBuilder(
        animation: _liveShare,
        builder: (rowContext, _) => LiveShareOption(
          isSharing: _liveShare.isSharing,
          onTap: () {
            Navigator.of(rowContext).maybePop();
            unawaited(_toggleLiveShare());
          },
        ),
      ),
    );
  }

  Future<void> _openPuckSkinPicker() async {
    final selected = await PuckSkinPickerSheet.show(
      context,
      repository: sl<PuckSkinRepository>(),
    );
    if (selected == null || !mounted) return;
    setState(() => _puckController.selectedSkin = selected);
    await _setupMotorcyclePuck();
  }

  Future<void> _toggleLiveShare() async {
    final l10n = AppLocalizations.of(context)!;
    if (_liveShare.isSharing) {
      await _liveShare.stop();
      if (mounted) _toast.show(context, l10n.liveShareStopped);
      return;
    }

    final tier =
        context.read<AuthProvider>().currentUser?.tier ?? UserTier.free;
    if (!TierLimits.canShareLiveLocation(tier)) {
      if (!mounted) return;
      TierUpsellSheet.show(
        context,
        requiredTier: UserTier.plus,
        featureTitle: l10n.liveSharePlusOnlyTitle,
        featureDescription: l10n.liveSharePlusOnlyMessage,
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
      _toast.show(context, l10n.liveShareStarted);
    } else {
      _toast.show(context, l10n.liveShareStartFailed);
    }
  }

  Future<void> _publishRouteToGroup(BuildContext context) async {
    final mapState = context.read<MapBloc>().state;
    final l10n = AppLocalizations.of(context)!;
    if (mapState.routeOptions.isEmpty) {
      _toast.show(context, l10n.createRouteFirst);
      return;
    }
    final route = mapState.routeOptions[mapState.selectedRouteIndex];
    final points = route.geometry.coordinates
        .map((p) => Point(coordinates: p))
        .toList();
    if (points.length < 2) {
      _toast.show(context, l10n.routeInvalid);
      return;
    }
    final ok = await _liveRide.publishRoute(
      geometry: PolylineCodec.encode(points),
      profile: 'driving',
      distanceMeters: route.distanceMeters,
      durationSeconds: route.durationSeconds.round(),
    );
    if (!mounted) return;
    _toast.show(
      this.context,
      ok ? l10n.routeSentToGroup : l10n.routeSendFailed,
    );
  }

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

  void _confirmRoutePlan() {
    final mapState = context.read<MapBloc>().state;
    final l10n = AppLocalizations.of(context)!;
    final start = mapState.startPoint;
    final end = mapState.endPoint;
    if (start == null || end == null || mapState.routeOptions.isEmpty) {
      _toast.show(context, l10n.selectStartAndDestinationFirst);
      return;
    }
    final route = mapState.routeOptions[mapState.selectedRouteIndex];
    final points = route.geometry.coordinates
        .map((p) => Point(coordinates: p))
        .toList();
    if (points.length < 2) {
      _toast.show(context, l10n.routeInvalid);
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

  double _getBottomBarHeight(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final double scale = (size.width / 390).clamp(0.85, 1.2);
    return (10.0 * scale) + (bottomPadding > 0 ? bottomPadding : 15.0);
  }

  // ── UI Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final topSafe = MediaQuery.viewPaddingOf(context).top;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _isPlanning
          ? MapUseRouteFab(onConfirm: _confirmRoutePlan)
          : null,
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
              final sharedMessage = AppLocalizations.of(
                context,
              )!.routeSharedSuccess;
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
                      _toast.show(this.context, sharedMessage);
                    }
                  },
                ),
              );
            } else {
              _toast.show(
                context,
                state.rideSaved!
                    ? AppLocalizations.of(context)!.rideSaved
                    : AppLocalizations.of(context)!.rideSaveFailed,
              );
            }
            context.read<MapBloc>().add(MapRideSaveAcknowledged());
          }

          if (state.status == MapStatus.error && state.error != null) {
            final l10n = AppLocalizations.of(context)!;
            _toast.show(context, _resolveMapErrorMessage(state.error!, l10n));
          }

          _annotations.updateMarkers(
            state.startPoint?.point,
            state.endPoint?.point,
          );
          _annotations.renderRoutes(
            state.routeOptions,
            state.selectedRouteIndex,
          );
          unawaited(_annotations.renderSharedRoute());

          if (state.routeOptions.isNotEmpty) {
            final activeRoute = state.routeOptions[state.selectedRouteIndex];
            final activeRouteKey = _annotations.routeSignature(activeRoute);
            if (_lastActiveRouteKey != activeRouteKey) {
              _lastActiveRouteKey = activeRouteKey;
              if (!state.isNavigating) {
                unawaited(_camera.fitCameraToRoute(_mapboxMap, activeRoute));
              }
              _offlineCache.scheduleRouteCache(
                _mapboxMap,
                activeRoute,
                styleUri: _currentStyleUri ?? _resolveStyleUri(),
              );
              _annotations.scheduleRoutePoiScan(
                _mapboxMap,
                activeRoute,
                onPoisCollected: (pois) =>
                    context.read<MapBloc>().add(MapRoutePoisUpdated(pois)),
              );
            }

            _annotations.renderStepHighlight(
              activeRoute,
              state.selectedStepIndex,
            );
          } else {
            if (_offlineCache.hasTileStore) {
              unawaited(_offlineCache.clearOldCache());
            }
            _annotations.renderStepHighlight(null, null);
            _annotations.resetPoiSignature();
            _lastActiveRouteKey = null;
          }

          _annotations.updatePoiMarkers(
            state.routePois,
            selectedIndex: state.selectedPoiIndex,
          );

          if (state.selectedPoiIndex != null &&
              state.selectedPoiIndex! >= 0 &&
              state.selectedPoiIndex! < state.routePois.length) {
            unawaited(
              _camera.focusOnPoi(
                _mapboxMap,
                state.routePois[state.selectedPoiIndex!],
              ),
            );
          }

          if (state.isNavigating || state.isFreeRiding) {
            _syncWakelock(true);
            _startRecordingSubscription(context.read<MapBloc>());
          } else {
            _syncWakelock(false);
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
                child: _camera.initialCameraReady
                    ? MapWidget(
                        key: const ValueKey('mapWidget'),
                        styleUri: _initialStyleUri,
                        androidHostingMode:
                            AndroidPlatformViewHostingMode.TLHC_VD,
                        viewport: _camera.initialViewport,
                        onMapCreated: _onMapCreated,
                        onMapLoadedListener: _onMapLoaded,
                        onStyleLoadedListener: _onStyleLoaded,
                        onCameraChangeListener: (e) => _camera.onCameraChanged(
                          e,
                          isMounted: () => mounted,
                        ),
                        onMapIdleListener: (_) => _camera.onMapIdle(
                          _mapboxMap,
                          isMounted: () => mounted,
                          onBoundsReady: (center, bounds) => context
                              .read<MapBloc>()
                              .add(MapCameraMoved(center, bounds: bounds)),
                        ),
                      )
                    : Container(
                        color: const Color(0xFF1A1A1A),
                        child: const Center(child: CircularProgressIndicator()),
                      ),
              ),

              if (!isNavigating)
                Positioned(
                  right: _fabRightPadding,
                  top: topSafe + 12 + 52 + 16,
                  child: RepaintBoundary(
                    child: MapControlsOverlay(
                      isFreeRiding: isFreeRiding,
                      isPlanning: _isPlanning,
                      isLoadingLocation: _camera.isLoadingLocation,
                      compassRotation: _camera.compassRotation,
                      onSettingsPressed: _onMapSettingsPressed,
                      onLocatePressed: () => _camera.determinePosition(
                        _mapboxMap,
                        l10n: AppLocalizations.of(context)!,
                        isMounted: () => mounted,
                        onMessage: (msg) => _toast.show(context, msg),
                        onLocationCentered: _autoFillStartIfEmpty,
                      ),
                      onCompassPressed: () =>
                          _camera.resetMapBearing(_mapboxMap),
                      onStartFreeRide: () => unawaited(_beginFreeRide()),
                    ),
                  ),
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
                  child: MapLiveRidePanel(
                    liveRide: _liveRide,
                    onPublishRoute: () => _publishRouteToGroup(context),
                  ),
                ),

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

              if (!isNavigating &&
                  _liveShare.isSharing &&
                  !_liveRide.isActive &&
                  !(AppFeatureFlags.showRoamingMode && _roaming.isActive))
                Positioned(
                  left: 16,
                  top: topSafe + 12 + 52 + 16,
                  child: const MapLiveShareBadge(),
                ),

              if (!isNavigating)
                Positioned(
                  right: _fabRightPadding + 4,
                  bottom: _getBottomBarHeight(context) + 160,
                  child: RepaintBoundary(
                    child: MapSpeedBadge(speedListenable: _currentSpeedKmh),
                  ),
                ),

              if (isRerouting)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topSafe + 12,
                  child: const Center(child: MapReroutingBanner()),
                ),

              if (isFreeRiding && !isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topSafe + 12 + 52 + 16,
                  child: Center(
                    child: MapFreeRideHud(
                      speedListenable: _currentSpeedKmh,
                      onStop: () =>
                          context.read<MapBloc>().add(MapStopFreeRide()),
                    ),
                  ),
                ),

              if (!isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: RepaintBoundary(
                    child: MediaQuery.removeViewInsets(
                      context: context,
                      removeBottom: true,
                      child: MapBottomSheet(
                        bottomBarHeight: _getBottomBarHeight(context),
                        planningMode: _isPlanning,
                      ),
                    ),
                  ),
                ),

              if (isNavigating)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: RepaintBoundary(child: NavigationTopHud()),
                ),

              if (isNavigating)
                Positioned(
                  top: MediaQuery.viewPaddingOf(context).top + 100,
                  left: 16,
                  right: 16,
                  child: const RepaintBoundary(
                    child: NavigationSpeakingIndicator(),
                  ),
                ),

              if (isNavigating)
                Positioned(
                  right: _fabRightPadding,
                  bottom: MediaQuery.paddingOf(context).bottom + 150,
                  child: RepaintBoundary(
                    child: MapRecenterButton(
                      onPressed: () => unawaited(
                        _camera.lockCameraToCurrentLocation(
                          _mapboxMap,
                          isMounted: () => mounted,
                        ),
                      ),
                    ),
                  ),
                ),

              if (isNavigating)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: RepaintBoundary(
                    child: NavigationBottomHud(
                      speedListenable: _currentSpeedKmh,
                    ),
                  ),
                ),

              if (_isPlanning)
                Positioned(
                  left: 16,
                  top: topSafe + 12 + 52 + 16,
                  child: MapPlannerCloseButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),

              if (_preloadedRouteLabel != null &&
                  state.isRouteActive &&
                  !isNavigating)
                Positioned(
                  left: 16,
                  right: 72,
                  top: topSafe + 12 + 52 + 16,
                  child: MapPreloadedRouteBanner(
                    label: _preloadedRouteLabel!,
                    onClear: _clearPreloadedRoute,
                  ),
                ),

              if (_freeRideCountdown != null)
                Positioned.fill(
                  child: MapFreeRideCountdownOverlay(
                    countdownValue: _freeRideCountdown!,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
