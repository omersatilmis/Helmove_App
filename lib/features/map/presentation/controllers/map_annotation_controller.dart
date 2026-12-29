import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/utils/app_logger.dart';
import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/core/utils/route_geometry.dart';
import '../../../group_ride/presentation/live_ride/live_ride_controller.dart';
import '../../../group_ride/presentation/live_ride/rider_marker_factory.dart';
import '../../../roaming/presentation/map/roaming_map_layer.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/route_entity.dart';

/// Harita üzerindeki tüm çizim katmanlarını kalıcı [GeoJsonSource] + diff
/// tabanlı annotation güncellemeleriyle (sıfır `deleteAll()`) yöneten
/// controller.
class MapAnnotationController {
  /// Seçili rota — marka turuncusu.
  static const Color _routeSelectedColor = AppColors.primary;

  // Casing ile asıl çizginin genişlik farkı.
  static const double _routeCasingWidth = 9.5;
  static const double _routeSelectedWidth = 7.0;

  // Trail optimizasyon sabitleri (Faz 3.2).
  static const double _trailMinPointDistanceMeters = 4.0;
  static const int _trailMaxPointsBeforeSimplify = 200;
  static const Duration _trailThrottleInterval = Duration(milliseconds: 500);

  // Avatar/ok bitmap'leri dpr 3'te üretilir; harita üzerinde logical boyut.
  static const double _riderIconSize = 1 / 3.0;
  static const double _riderArrowOrbit = 30.0; // px, avatar çevresi

  // Kalıcı GeoJSON kaynak & katman kimlikleri (Z-sırası: alttan üste).
  static const _altRouteSourceId = 'helmove-alt-route-source';
  static const _altRouteLayerId = 'helmove-alt-route-layer';
  static const _routeCasingSourceId = 'helmove-route-casing-source';
  static const _routeCasingLayerId = 'helmove-route-casing-layer';
  static const _routeMainSourceId = 'helmove-route-main-source';
  static const _routeMainLayerId = 'helmove-route-main-layer';
  static const _stepHighlightSourceId = 'helmove-step-highlight-source';
  static const _stepHighlightLayerId = 'helmove-step-highlight-layer';
  static const _sharedRouteSourceId = 'helmove-shared-route-source';
  static const _sharedRouteLayerId = 'helmove-shared-route-layer';
  static const _trailSourceId = 'helmove-trail-source';
  static const _trailLayerId = 'helmove-trail-layer';

  static const _emptyFeatureCollection =
      '{"type":"FeatureCollection","features":[]}';

  final LiveRideController _liveRide;
  final RoamingMapLayer _roamLayer;
  final bool Function() _isDarkMode;
  final bool Function() _isPlanning;
  final bool Function() _isMounted;
  final bool Function() _isDrawnAsActiveRoute;

  MapboxMap? _mapboxMap;
  bool _sourcesReady = false;

  // Tekil / diff tabanlı annotation manager'ları (yalnızca nokta marker'ları).
  CircleAnnotationManager? _markerManager;
  CircleAnnotation? _endMarker;
  Point? _lastEndPoint;
  int _markerRenderGen = 0;

  CircleAnnotationManager? _poiMarkerManager;
  final List<CircleAnnotation> _poiMarkers = [];
  String? _lastPoiRenderSignature;

  // POI tarama (harita üzerinde label sorgusu).
  Timer? _poiScanTimer;
  bool _poiScanInFlight = false;
  String? _lastPoiSignature;

  // Rota cache / değişim imzaları.
  String? _lastRouteRenderSignature;
  String? _lastStepRenderSignature;
  String? _lastSharedRouteGeometry;
  bool _sharedRouteVisible = false;

  // Live ride (grup canlı konum marker'ları).
  PointAnnotationManager? _riderAvatarManager;
  PointAnnotationManager? _riderArrowManager;
  final Map<int, PointAnnotation> _riderAvatarAnn = {};
  final Map<int, PointAnnotation> _riderArrowAnn = {};
  final Map<int, (double lat, double lng, double heading)> _riderLastPose = {};
  Uint8List? _arrowBitmapMember;
  Uint8List? _arrowBitmapOrganizer;
  bool _liveRenderInFlight = false;
  bool _liveRenderQueued = false;

  // Navigation / ride recording trail.
  final List<Point> trailPoints = [];
  Timer? _trailThrottleTimer;
  DateTime _lastTrailPushAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _trailDirty = false;

  MapAnnotationController({
    required LiveRideController liveRide,
    required RoamingMapLayer roamLayer,
    required bool Function() isDarkMode,
    required bool Function() isPlanning,
    required bool Function() isMounted,
    required bool Function() isDrawnAsActiveRoute,
  }) : _liveRide = liveRide,
       _roamLayer = roamLayer,
       _isDarkMode = isDarkMode,
       _isPlanning = isPlanning,
       _isMounted = isMounted,
       _isDrawnAsActiveRoute = isDrawnAsActiveRoute;

  // Alternatif (seçili olmayan) rota tema-bağımlı.
  Color get _routeUnselectedColor =>
      _isDarkMode() ? const Color(0xFFAAB8CC) : const Color(0xFF556677);

  // Casing (rota kenarlığı) tema-bağımlı.
  Color get _routeCasingColor =>
      _isDarkMode() ? const Color(0xFF12100E) : Colors.white;

  Future<void> initManagers(MapboxMap? mapboxMap) async {
    if (mapboxMap == null) return;
    _mapboxMap = mapboxMap;
    _sourcesReady = false;

    // Stil yeniden yüklendiyse kaynak & katmanları tek seferde kur.
    await _ensureGeoJsonLayers(mapboxMap);

    _markerManager = await mapboxMap.annotations
        .createCircleAnnotationManager();
    _endMarker = null;
    _lastEndPoint = null;

    _poiMarkerManager = await mapboxMap.annotations
        .createCircleAnnotationManager();
    _poiMarkers.clear();
    _lastPoiRenderSignature = null;

    // Diğer sürücüler: önce oklar (alt katman), sonra avatarlar (üst katman).
    _riderArrowManager = await mapboxMap.annotations
        .createPointAnnotationManager();
    await _riderArrowManager?.setIconRotationAlignment(
      IconRotationAlignment.MAP,
    );
    _riderAvatarManager = await mapboxMap.annotations
        .createPointAnnotationManager();

    // Stil reload sonrası eski annotation referansları ve imzalar sıfırlanır.
    _riderAvatarAnn.clear();
    _riderArrowAnn.clear();
    _riderLastPose.clear();
    _lastSharedRouteGeometry = null;
    _sharedRouteVisible = false;
    _lastRouteRenderSignature = null;
    _lastStepRenderSignature = null;

    // Varsa mevcut trail nokta dizisini yeni kaynağa hemen yaz.
    if (trailPoints.length >= 2) {
      unawaited(_pushTrailGeoJson());
    }

    // Harita zaten aktif bir grup sürüşüyle açıldıysa canlı katmanı çiz.
    if (_liveRide.isActive) scheduleLiveRideRender();

    // Gezinti modu katmanı (kendi render'ını attach içinde tetikler).
    if (AppFeatureFlags.showRoamingMode && !_isPlanning()) {
      await _roamLayer.attach(mapboxMap);
    }
  }

  /// Kalıcı GeoJSON kaynaklarını ve çizgi katmanlarını alt → üst sırada ekler.
  Future<void> _ensureGeoJsonLayers(MapboxMap mapboxMap) async {
    final style = mapboxMap.style;
    final specs = <({String sourceId, String layerId, LineLayer layer})>[
      (
        sourceId: _altRouteSourceId,
        layerId: _altRouteLayerId,
        layer: LineLayer(
          id: _altRouteLayerId,
          sourceId: _altRouteSourceId,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
          lineColor: _routeUnselectedColor.toARGB32(),
          lineWidth: 4.0,
          lineOpacity: 0.6,
        ),
      ),
      (
        sourceId: _routeCasingSourceId,
        layerId: _routeCasingLayerId,
        layer: LineLayer(
          id: _routeCasingLayerId,
          sourceId: _routeCasingSourceId,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
          lineColor: _routeCasingColor.toARGB32(),
          lineWidth: _routeCasingWidth,
          lineOpacity: 0.95,
        ),
      ),
      (
        sourceId: _routeMainSourceId,
        layerId: _routeMainLayerId,
        layer: LineLayer(
          id: _routeMainLayerId,
          sourceId: _routeMainSourceId,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
          lineColorExpression: ['get', 'color'],
          lineWidth: _routeSelectedWidth,
          lineOpacity: 0.95,
        ),
      ),
      (
        sourceId: _stepHighlightSourceId,
        layerId: _stepHighlightLayerId,
        layer: LineLayer(
          id: _stepHighlightLayerId,
          sourceId: _stepHighlightSourceId,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
          lineColor: const Color(0xFFFFC107).toARGB32(),
          lineWidth: 8.0,
          lineOpacity: 0.95,
        ),
      ),
      (
        sourceId: _sharedRouteSourceId,
        layerId: _sharedRouteLayerId,
        layer: LineLayer(
          id: _sharedRouteLayerId,
          sourceId: _sharedRouteSourceId,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
          lineColor: const Color(0xFF7C4DFF).toARGB32(),
          lineWidth: 6.0,
          lineOpacity: 0.9,
        ),
      ),
      (
        sourceId: _trailSourceId,
        layerId: _trailLayerId,
        layer: LineLayer(
          id: _trailLayerId,
          sourceId: _trailSourceId,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
          lineColor: const Color(0xFFFF6B35).toARGB32(),
          lineWidth: 4.0,
          lineOpacity: 0.9,
        ),
      ),
    ];

    for (final spec in specs) {
      try {
        if (!await style.styleSourceExists(spec.sourceId)) {
          await style.addSource(
            GeoJsonSource(id: spec.sourceId, data: _emptyFeatureCollection),
          );
        }
        if (!await style.styleLayerExists(spec.layerId)) {
          await style.addLayer(spec.layer);
        }
      } catch (e) {
        AppLogger.warning(
          'MapAnnotationController: Failed registering ${spec.layerId}: $e',
        );
      }
    }
    _sourcesReady = true;
  }

  /// Tema (ışık preseti) değiştiğinde rota kenarlığı ve alternatif rota
  /// renklerini katmanı yeniden kurmadan günceller.
  Future<void> updateThemeColors() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null || !_sourcesReady) return;
    try {
      await mapboxMap.style.setStyleLayerProperty(
        _altRouteLayerId,
        'line-color',
        _colorToHex(_routeUnselectedColor),
      );
      await mapboxMap.style.setStyleLayerProperty(
        _routeCasingLayerId,
        'line-color',
        _colorToHex(_routeCasingColor),
      );
    } catch (e) {
      AppLogger.warning('MapAnnotationController: theme color sync failed: $e');
    }
  }

  Future<void> _setGeoJsonData(String sourceId, String geoJson) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null || !_sourcesReady) return;
    try {
      await mapboxMap.style.setStyleSourceProperty(sourceId, 'data', geoJson);
    } catch (e) {
      AppLogger.warning(
        'MapAnnotationController: GeoJSON update failed ($sourceId): $e',
      );
    }
  }

  /// Eşzamanlı render'ları serileştirir: bir render sürerken gelen istekler
  /// tek bir kuyruğa düşer (annotation manager'larda yarış olmasın).
  void scheduleLiveRideRender() {
    if (_liveRenderInFlight) {
      _liveRenderQueued = true;
      return;
    }
    _liveRenderInFlight = true;
    unawaited(() async {
      try {
        await renderSharedRoute();
        await renderRiders();
      } finally {
        _liveRenderInFlight = false;
        if (_liveRenderQueued) {
          _liveRenderQueued = false;
          scheduleLiveRideRender();
        }
      }
    }());
  }

  Future<void> renderSharedRoute() async {
    if (!_sourcesReady || !_isMounted()) return;

    final geometry = _liveRide.sharedRoute?.geometry;
    final hasRoute =
        _liveRide.isActive &&
        geometry != null &&
        geometry.isNotEmpty &&
        !_isDrawnAsActiveRoute();

    if (!hasRoute) {
      if (_sharedRouteVisible || _lastSharedRouteGeometry != null) {
        await _setGeoJsonData(_sharedRouteSourceId, _emptyFeatureCollection);
        _sharedRouteVisible = false;
        _lastSharedRouteGeometry = null;
      }
      return;
    }

    if (geometry == _lastSharedRouteGeometry && _sharedRouteVisible) {
      return; // değişmedi
    }

    final points = PolylineCodec.decode(geometry);
    if (points.length < 2) {
      if (_sharedRouteVisible) {
        await _setGeoJsonData(_sharedRouteSourceId, _emptyFeatureCollection);
        _sharedRouteVisible = false;
      }
      _lastSharedRouteGeometry = null;
      return;
    }

    final featureCollection = _lineFeatureCollection([
      _lineFeature(
        points.map((p) => p.coordinates).toList(),
        const <String, Object>{},
      ),
    ]);
    await _setGeoJsonData(_sharedRouteSourceId, featureCollection);
    _sharedRouteVisible = true;
    _lastSharedRouteGeometry = geometry;
  }

  Future<void> renderRiders() async {
    final avatarManager = _riderAvatarManager;
    final arrowManager = _riderArrowManager;
    if (avatarManager == null || arrowManager == null) return;

    if (!_liveRide.isActive) {
      await _clearTrackedRiders(avatarManager, arrowManager);
      return;
    }

    final riders = _liveRide.riders;
    final activeIds = riders.map((r) => r.userId).toSet();

    // Ayrılan sürücülerin marker'larını tek tek sil (deleteAll yok).
    final removed = _riderAvatarAnn.keys
        .where((id) => !activeIds.contains(id))
        .toList();
    for (final id in removed) {
      _riderLastPose.remove(id);
      final avatar = _riderAvatarAnn.remove(id);
      if (avatar != null) await avatarManager.delete(avatar);
      final arrow = _riderArrowAnn.remove(id);
      if (arrow != null) await arrowManager.delete(arrow);
    }

    for (final rider in riders) {
      final headingDeg = rider.heading ?? 0.0;
      final existingAvatar = _riderAvatarAnn[rider.userId];
      if (existingAvatar != null) {
        final prevPose = _riderLastPose[rider.userId];
        if (prevPose != null &&
            (prevPose.$1 - rider.lat).abs() < 1e-6 &&
            (prevPose.$2 - rider.lng).abs() < 1e-6 &&
            (prevPose.$3 - headingDeg).abs() < 1.0) {
          continue; // konum ve yön değişmedi
        }

        final point = Point(coordinates: Position(rider.lng, rider.lat));
        final offset = _arrowOffsetFor(headingDeg);
        existingAvatar.geometry = point;
        await avatarManager.update(existingAvatar);
        final existingArrow = _riderArrowAnn[rider.userId];
        if (existingArrow != null) {
          existingArrow.geometry = point;
          existingArrow.iconRotate = headingDeg;
          existingArrow.iconOffset = offset;
          await arrowManager.update(existingArrow);
        }
        _riderLastPose[rider.userId] = (rider.lat, rider.lng, headingDeg);
        continue;
      }

      // Yeni sürücü — avatar + ok oluştur.
      final point = Point(coordinates: Position(rider.lng, rider.lat));
      final offset = _arrowOffsetFor(headingDeg);
      final ringColor = rider.isOrganizer
          ? const Color(0xFFFFB300)
          : const Color(0xFF2962FF);
      final avatarBytes = await RiderMarkerFactory.buildAvatar(
        userId: rider.userId,
        photoUrl: rider.profilePictureUrl,
        displayName: rider.displayName,
        ringColor: ringColor,
      );
      if (!_isMounted() || !_liveRide.isActive) return;

      final arrowBytes = await _arrowBitmapFor(rider.isOrganizer);
      if (!_isMounted() || !_liveRide.isActive) return;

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
          textColor: Colors.white.toARGB32(),
          textHaloColor: Colors.black.toARGB32(),
          textHaloWidth: 1.4,
          textAnchor: TextAnchor.TOP,
        ),
      );
      _riderAvatarAnn[rider.userId] = avatar;
      _riderLastPose[rider.userId] = (rider.lat, rider.lng, headingDeg);
    }
  }

  Future<void> _clearTrackedRiders(
    PointAnnotationManager avatarManager,
    PointAnnotationManager arrowManager,
  ) async {
    if (_riderAvatarAnn.isEmpty && _riderArrowAnn.isEmpty) return;
    final avatars = _riderAvatarAnn.values.toList();
    final arrows = _riderArrowAnn.values.toList();
    _riderAvatarAnn.clear();
    _riderArrowAnn.clear();
    _riderLastPose.clear();
    for (final ann in avatars) {
      try {
        await avatarManager.delete(ann);
      } catch (e) {
        AppLogger.warning('MapAnnotationController: delete avatar failed: $e');
      }
    }
    for (final ann in arrows) {
      try {
        await arrowManager.delete(ann);
      } catch (e) {
        AppLogger.warning('MapAnnotationController: delete arrow failed: $e');
      }
    }
  }

  List<double> _arrowOffsetFor(double headingDeg) {
    final rad = headingDeg * math.pi / 180.0;
    final x = _riderArrowOrbit * math.sin(rad);
    final y = -_riderArrowOrbit * math.cos(rad);
    return [x, y];
  }

  Future<Uint8List> _arrowBitmapFor(bool isOrganizer) async {
    if (isOrganizer) {
      return _arrowBitmapOrganizer ??= await RiderMarkerFactory.buildArrow(
        color: const Color(0xFFFFB300),
      );
    }
    return _arrowBitmapMember ??= await RiderMarkerFactory.buildArrow(
      color: const Color(0xFF2962FF),
    );
  }

  /// Bitiş marker'ını silmeden yerinde günceller (`deleteAll()` yok).
  Future<void> updateMarkers(Point? start, Point? end) async {
    final manager = _markerManager;
    if (manager == null) return;

    final gen = ++_markerRenderGen;

    if (end == null) {
      final existing = _endMarker;
      if (existing != null) {
        _endMarker = null;
        _lastEndPoint = null;
        try {
          await manager.delete(existing);
        } catch (e) {
          AppLogger.warning('MapAnnotationController: delete marker error: $e');
        }
      }
      return;
    }

    final prev = _lastEndPoint;
    if (_endMarker != null &&
        prev != null &&
        (prev.coordinates.lat - end.coordinates.lat).abs() < 1e-6 &&
        (prev.coordinates.lng - end.coordinates.lng).abs() < 1e-6) {
      return; // konum değişmedi
    }

    final existing = _endMarker;
    if (existing != null) {
      existing.geometry = end;
      _lastEndPoint = end;
      try {
        await manager.update(existing);
      } catch (e) {
        AppLogger.warning('MapAnnotationController: update marker error: $e');
      }
      return;
    }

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
        await manager.delete(created);
        return;
      }
      _endMarker = created;
      _lastEndPoint = end;
    } catch (e) {
      debugPrint('Error creating end marker: $e');
    }
  }

  /// Rota ve alternatif rotaları sabit ID'li [GeoJsonSource] kaynaklarına
  /// flicker olmadan tek seferde yazar.
  Future<void> renderRoutes(
    List<RouteEntity> routes,
    int selectedIndex,
  ) async {
    if (!_sourcesReady) return;

    final signature = routes.isEmpty
        ? 'empty'
        : '$selectedIndex|${routes.map(routeSignature).join(';')}';
    if (signature == _lastRouteRenderSignature) return;
    _lastRouteRenderSignature = signature;

    if (routes.isEmpty) {
      await Future.wait([
        _setGeoJsonData(_altRouteSourceId, _emptyFeatureCollection),
        _setGeoJsonData(_routeCasingSourceId, _emptyFeatureCollection),
        _setGeoJsonData(_routeMainSourceId, _emptyFeatureCollection),
      ]);
      return;
    }

    final altFeatures = <Map<String, Object>>[];
    final casingFeatures = <Map<String, Object>>[];
    final mainFeatures = <Map<String, Object>>[];

    for (var i = 0; i < routes.length; i++) {
      final route = routes[i];
      final coords = route.geometry.coordinates;
      if (coords.length < 2) continue;

      if (i != selectedIndex) {
        altFeatures.add(_lineFeature(coords, const <String, Object>{}));
        continue;
      }

      casingFeatures.add(_lineFeature(coords, const <String, Object>{}));

      final congestion = route.congestion;
      if (congestion == null || congestion.isEmpty) {
        mainFeatures.add(
          _lineFeature(coords, {
            'color': _colorToHex(_routeSelectedColor),
          }),
        );
        continue;
      }

      final segment = <Position>[coords[0]];
      String current = _congestionForIndex(0, congestion);

      for (var j = 0; j < coords.length - 1; j++) {
        final next = coords[j + 1];
        final level = _congestionForIndex(j, congestion);
        if (level != current && segment.length > 1) {
          mainFeatures.add(
            _lineFeature(List<Position>.from(segment), {
              'color': _colorToHex(_congestionColor(current)),
            }),
          );
          segment
            ..clear()
            ..add(coords[j]);
          current = level;
        }
        segment.add(next);
      }

      if (segment.length > 1) {
        mainFeatures.add(
          _lineFeature(segment, {
            'color': _colorToHex(_congestionColor(current)),
          }),
        );
      }
    }

    await Future.wait([
      _setGeoJsonData(_altRouteSourceId, _lineFeatureCollection(altFeatures)),
      _setGeoJsonData(
        _routeCasingSourceId,
        _lineFeatureCollection(casingFeatures),
      ),
      _setGeoJsonData(_routeMainSourceId, _lineFeatureCollection(mainFeatures)),
    ]);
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

  String routeSignature(RouteEntity route) {
    final coords = route.geometry.coordinates;
    if (coords.isEmpty) {
      return '${route.distanceMeters.toStringAsFixed(1)}_${route.durationSeconds}';
    }

    final first = coords.first;
    final last = coords.last;
    return '${coords.length}_${route.distanceMeters.toStringAsFixed(1)}_${route.durationSeconds}_${first.lng.toStringAsFixed(4)}_${first.lat.toStringAsFixed(4)}_${last.lng.toStringAsFixed(4)}_${last.lat.toStringAsFixed(4)}';
  }

  Future<void> renderStepHighlight(RouteEntity? route, int? stepIndex) async {
    if (!_sourcesReady) return;

    final hasValidStep =
        route != null &&
        stepIndex != null &&
        stepIndex >= 0 &&
        stepIndex < route.steps.length &&
        route.steps[stepIndex].geometry != null &&
        route.steps[stepIndex].geometry!.coordinates.length >= 2;

    final signature = hasValidStep
        ? '${routeSignature(route)}#$stepIndex'
        : 'empty';
    if (signature == _lastStepRenderSignature) return;
    _lastStepRenderSignature = signature;

    if (!hasValidStep) {
      await _setGeoJsonData(_stepHighlightSourceId, _emptyFeatureCollection);
      return;
    }

    final coords = route.steps[stepIndex].geometry!.coordinates;
    await _setGeoJsonData(
      _stepHighlightSourceId,
      _lineFeatureCollection([
        _lineFeature(coords, const <String, Object>{}),
      ]),
    );
  }

  void resetPoiSignature() => _lastPoiSignature = null;

  void scheduleRoutePoiScan(
    MapboxMap? mapboxMap,
    RouteEntity route, {
    required ValueChanged<List<LocationEntity>> onPoisCollected,
  }) {
    _poiScanTimer?.cancel();
    _poiScanTimer = Timer(const Duration(milliseconds: 900), () {
      _collectRoutePois(mapboxMap, route, onPoisCollected: onPoisCollected);
    });
  }

  Future<void> _collectRoutePois(
    MapboxMap? mapboxMap,
    RouteEntity route, {
    required ValueChanged<List<LocationEntity>> onPoisCollected,
  }) async {
    if (_poiScanInFlight || mapboxMap == null) return;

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
      const sampleTarget = 30;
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

      if (_isMounted()) {
        onPoisCollected(poiList);
      }
    } catch (e) {
      debugPrint('Route POI scan error: $e');
    } finally {
      _poiScanInFlight = false;
    }
  }

  /// POI marker'larını imza kontrolü ve yerinde `update()` / tekil `delete()`
  /// ile günceller (`deleteAll()` yok).
  Future<void> updatePoiMarkers(
    List<LocationEntity> pois, {
    int? selectedIndex,
  }) async {
    final manager = _poiMarkerManager;
    if (manager == null) return;

    final signature = pois.isEmpty
        ? 'empty'
        : '$selectedIndex|${pois.map((p) => '${p.point.coordinates.lat.toStringAsFixed(5)},${p.point.coordinates.lng.toStringAsFixed(5)}').join(';')}';
    if (signature == _lastPoiRenderSignature) return;
    _lastPoiRenderSignature = signature;

    // Fazla marker'ları tek tek sil.
    while (_poiMarkers.length > pois.length) {
      final removed = _poiMarkers.removeLast();
      try {
        await manager.delete(removed);
      } catch (e) {
        AppLogger.warning('MapAnnotationController: delete POI error: $e');
      }
    }

    // Mevcut marker'ları yerinde güncelle.
    final updateCount = math.min(_poiMarkers.length, pois.length);
    for (var i = 0; i < updateCount; i++) {
      final poi = pois[i];
      final isSelected = selectedIndex != null && selectedIndex == i;
      final marker = _poiMarkers[i]
        ..geometry = poi.point
        ..circleColor = (isSelected
                ? const Color(0xFF2E7DFF)
                : const Color(0xFFFFC107))
            .toARGB32()
        ..circleRadius = isSelected ? 7 : 5
        ..circleStrokeColor = (isSelected ? Colors.white : Colors.black)
            .toARGB32()
        ..circleStrokeWidth = isSelected ? 1.6 : 1.2;
      try {
        await manager.update(marker);
      } catch (e) {
        AppLogger.warning('MapAnnotationController: update POI error: $e');
      }
    }

    // Yeni eklenen POI'leri oluştur.
    if (pois.length > updateCount) {
      final options = <CircleAnnotationOptions>[];
      for (var i = updateCount; i < pois.length; i++) {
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
      _poiMarkers.addAll(created.whereType<CircleAnnotation>());
    }
  }

  /// Yeni GPS noktasını mesafe filtresi (`>= 4 m`) ve `> 200` nokta
  /// sadeleştirmesi ile sürüş izine ekler; `500 ms` throttle ile çizer.
  bool addTrailPoint(Point mapPoint) {
    if (trailPoints.isNotEmpty) {
      final dist = RouteGeometry.distanceMeters(trailPoints.last, mapPoint);
      if (dist < _trailMinPointDistanceMeters) return false;
    }

    trailPoints.add(mapPoint);
    if (trailPoints.length > _trailMaxPointsBeforeSimplify) {
      _simplifyTrailPoints();
    }
    _scheduleTrailUpdate();
    return true;
  }

  void _simplifyTrailPoints() {
    if (trailPoints.length <= 2) return;
    final simplified = <Point>[trailPoints.first];
    // İlk ve son nokta korunur; ara noktalar 2:1 seyreltilerek iz yumuşak kalır.
    for (var i = 1; i < trailPoints.length - 1; i += 2) {
      simplified.add(trailPoints[i]);
    }
    simplified.add(trailPoints.last);
    trailPoints
      ..clear()
      ..addAll(simplified);
  }

  void _scheduleTrailUpdate() {
    final now = DateTime.now();
    final elapsed = now.difference(_lastTrailPushAt);
    if (elapsed >= _trailThrottleInterval) {
      _trailThrottleTimer?.cancel();
      _trailThrottleTimer = null;
      _trailDirty = false;
      _lastTrailPushAt = now;
      unawaited(_pushTrailGeoJson());
      return;
    }

    _trailDirty = true;
    if (_trailThrottleTimer != null) return;
    final wait = _trailThrottleInterval - elapsed;
    _trailThrottleTimer = Timer(wait, () {
      _trailThrottleTimer = null;
      if (!_trailDirty) return;
      _trailDirty = false;
      _lastTrailPushAt = DateTime.now();
      unawaited(_pushTrailGeoJson());
    });
  }

  Future<void> _pushTrailGeoJson() async {
    if (!_sourcesReady || trailPoints.length < 2) return;
    await _setGeoJsonData(
      _trailSourceId,
      _lineFeatureCollection([
        _lineFeature(
          trailPoints.map((p) => p.coordinates).toList(),
          const <String, Object>{},
        ),
      ]),
    );
  }

  Future<void> clearTrailPolyline() async {
    _trailThrottleTimer?.cancel();
    _trailThrottleTimer = null;
    _trailDirty = false;
    trailPoints.clear();
    await _setGeoJsonData(_trailSourceId, _emptyFeatureCollection);
  }

  double? computeBearing() {
    if (trailPoints.length < 2) return null;
    final prev = trailPoints[trailPoints.length - 2].coordinates;
    final curr = trailPoints.last.coordinates;
    final dLon = (curr.lng - prev.lng) * math.pi / 180;
    final lat1 = prev.lat * math.pi / 180;
    final lat2 = curr.lat * math.pi / 180;
    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  Map<String, Object> _lineFeature(
    List<Position> coords,
    Map<String, Object> properties,
  ) {
    return {
      'type': 'Feature',
      'properties': properties,
      'geometry': {
        'type': 'LineString',
        'coordinates': coords.map((p) => [p.lng, p.lat]).toList(),
      },
    };
  }

  String _lineFeatureCollection(List<Map<String, Object>> features) {
    if (features.isEmpty) return _emptyFeatureCollection;
    return jsonEncode({
      'type': 'FeatureCollection',
      'features': features,
    });
  }

  String _colorToHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  void dispose() {
    _poiScanTimer?.cancel();
    _poiScanTimer = null;
    _trailThrottleTimer?.cancel();
    _trailThrottleTimer = null;
  }
}
