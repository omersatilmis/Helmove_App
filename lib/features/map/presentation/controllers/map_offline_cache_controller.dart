import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../domain/entities/route_entity.dart';

/// Harita çevrimdışı stil ve rota bölgesi (TileStore) önbellek yöneticisi.
class MapOfflineCacheController {
  static const int _diskQuotaBytes = 200 * 1024 * 1024;
  static const double _maxZoomLevel = 16.0;
  static const Duration _cacheDebounce = Duration(milliseconds: 700);
  static const String _routeRegionPrefix = 'route_';

  TileStore? _tileStore;
  OfflineManager? _offlineManager;
  Timer? _cacheTimer;
  bool _cacheInFlight = false;
  String? _lastTileRegionId;

  bool get hasTileStore => _tileStore != null;

  Future<void> initTileStore() async {
    _tileStore = await TileStore.createDefault();
    _tileStore?.setDiskQuota(_diskQuotaBytes);
  }

  Future<void> initStylePack(String styleUri) async {
    _offlineManager = await OfflineManager.create();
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

  void scheduleRouteCache(
    MapboxMap? mapboxMap,
    RouteEntity route, {
    required String styleUri,
  }) {
    _cacheTimer?.cancel();
    _cacheTimer = Timer(
      _cacheDebounce,
      () => _cacheRouteRegion(mapboxMap, route, styleUri: styleUri),
    );
  }

  Future<void> _cacheRouteRegion(
    MapboxMap? mapboxMap,
    RouteEntity route, {
    required String styleUri,
  }) async {
    if (_cacheInFlight) return;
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
        await clearOldCache(keepRegionId: regionId);
        return;
      }

      final options = TileRegionLoadOptions(
        geometry: geometry.toJson().cast<String?, Object?>(),
        descriptorsOptions: [
          TilesetDescriptorOptions(
            styleURI: styleUri,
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
      await clearOldCache(keepRegionId: regionId);
    } catch (e) {
      debugPrint('Route cache error: $e');
    } finally {
      _cacheInFlight = false;
    }
  }

  Future<void> clearOldCache({String? keepRegionId}) async {
    final tileStore = _tileStore;
    if (tileStore == null) return;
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

  void dispose() {
    _cacheTimer?.cancel();
    _cacheTimer = null;
  }
}
