import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:helmove/core/utils/app_logger.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/route_entity.dart';

/// Harita kamera konumu, takip modu, pusula rotasyonu ve GPS merkezleme
/// sorumluluklarını yöneten controller.
class MapCameraController {
  static const double maxZoomLevel = 16.0;
  static const Duration _compassUpdateInterval = Duration(milliseconds: 50);
  static const double _compassDeltaThresholdDeg = 0.8;

  static const _prefsLastLat = 'map.last_camera.lat';
  static const _prefsLastLng = 'map.last_camera.lng';
  static const _prefsLastZoom = 'map.last_camera.zoom';

  /// Default Center: Istanbul / Turkey (longitude, latitude)
  final Point defaultCenter = Point(coordinates: Position(28.9784, 41.0082));

  final ValueNotifier<bool> isLoadingLocation = ValueNotifier<bool>(false);
  final ValueNotifier<double> compassRotation = ValueNotifier<double>(0.0);

  CameraOptions? lastCamera;
  CameraOptions? initialCamera;
  bool initialCameraReady = false;
  bool didInitialGpsCenter = false;

  /// `MapWidget.viewport` için son bilinen veya başlangıç kamerası.
  ViewportState get initialViewport {
    final cam = lastCamera ?? initialCamera;
    final pad = cam?.padding;
    return CameraViewportState(
      center: cam?.center ?? defaultCenter,
      zoom: cam?.zoom ?? 12.0,
      bearing: cam?.bearing,
      pitch: cam?.pitch,
      padding: pad != null
          ? EdgeInsets.fromLTRB(pad.left, pad.top, pad.right, pad.bottom)
          : null,
    );
  }

  double _lastBearingDeg = 0.0;
  DateTime _lastCompassUpdateAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> resolveInitialCamera({
    required bool Function() isMounted,
    required VoidCallback onReady,
  }) async {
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
    } catch (e) {
      AppLogger.warning('MapPage: Failed reading cached camera: $e');
    }

    if (camera == null) {
      try {
        final last = await geo.Geolocator.getLastKnownPosition();
        if (last != null) {
          camera = CameraOptions(
            center: Point(coordinates: Position(last.longitude, last.latitude)),
            zoom: 15.0,
          );
        }
      } catch (e) {
        AppLogger.warning('MapPage: Failed reading last known position: $e');
      }
    }

    if (!isMounted()) return;
    initialCamera =
        camera ?? CameraOptions(center: defaultCenter, zoom: 12.0);
    initialCameraReady = true;
    // If we restored a real position, skip the post-load GPS jump.
    if (camera != null) didInitialGpsCenter = true;
    onReady();
  }

  Future<void> persistLastCamera(CameraState state) async {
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
    } catch (e) {
      AppLogger.warning('MapPage: Failed persisting camera state: $e');
    }
  }

  void updateMapPadding(BuildContext context, MapboxMap? mapboxMap) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    mapboxMap?.setCamera(
      CameraOptions(
        padding: MbxEdgeInsets(top: 0, left: 0, bottom: bottomInset, right: 0),
      ),
    );
  }

  Future<void> centerOnCurrentLocationSilently(
    MapboxMap? mapboxMap, {
    required bool Function() isMounted,
    required VoidCallback onLocationCentered,
  }) async {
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
      if (!isMounted()) return;
      final center = Point(
        coordinates: Position(position.longitude, position.latitude),
      );
      await mapboxMap?.setCamera(CameraOptions(center: center, zoom: 15.0));

      if (!isMounted()) return;
      onLocationCentered();
    } catch (e) {
      AppLogger.warning('MapPage: Silent center on location failed: $e');
    }
  }

  Future<void> determinePosition(
    MapboxMap? mapboxMap, {
    required AppLocalizations l10n,
    required bool Function() isMounted,
    required ValueChanged<String> onMessage,
    required VoidCallback onLocationCentered,
  }) async {
    isLoadingLocation.value = true;
    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!isMounted()) return;
        onMessage(l10n.map_location_services_disabled);
        return;
      }

      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
        if (permission == geo.LocationPermission.denied) {
          if (!isMounted()) return;
          onMessage(l10n.map_location_permission_denied);
          return;
        }
      }

      final position = await geo.Geolocator.getCurrentPosition();
      if (!isMounted()) return;
      final center = Point(
        coordinates: Position(position.longitude, position.latitude),
      );
      await mapboxMap?.setCamera(CameraOptions(center: center, zoom: 15.0));

      if (!isMounted()) return;
      onLocationCentered();
    } catch (e) {
      if (!isMounted()) return;
      onMessage(l10n.map_location_error);
    } finally {
      isLoadingLocation.value = false;
    }
  }

  void onCameraChanged(
    CameraChangedEventData event, {
    required bool Function() isMounted,
  }) {
    final now = DateTime.now();
    final bearing = event.cameraState.bearing;
    final delta = (bearing - _lastBearingDeg).abs();
    final shouldUpdate =
        delta >= _compassDeltaThresholdDeg ||
        now.difference(_lastCompassUpdateAt) >= _compassUpdateInterval;

    if (!shouldUpdate) return;

    _lastBearingDeg = bearing;
    _lastCompassUpdateAt = now;
    _updateCompassRotation(bearing, isMounted: isMounted);
  }

  Future<void> onMapIdle(
    MapboxMap? mapboxMap, {
    required bool Function() isMounted,
    required void Function(Point center, CoordinateBounds bounds) onBoundsReady,
  }) async {
    await captureCameraState(mapboxMap);

    // Update MapCenter in Bloc for search proximity
    if (isMounted() && mapboxMap != null) {
      final cameraState = await mapboxMap.getCameraState();
      final camera = CameraOptions(
        center: cameraState.center,
        zoom: cameraState.zoom,
        bearing: cameraState.bearing,
        pitch: cameraState.pitch,
        padding: cameraState.padding,
      );
      final bounds = await mapboxMap.coordinateBoundsForCamera(camera);
      if (isMounted()) {
        onBoundsReady(cameraState.center, bounds);
      }
    }
  }

  Future<void> captureCameraState(MapboxMap? mapboxMap) async {
    if (mapboxMap == null) return;
    final cameraState = await mapboxMap.getCameraState();
    lastCamera = CameraOptions(
      center: cameraState.center,
      zoom: cameraState.zoom,
      bearing: cameraState.bearing,
      pitch: cameraState.pitch,
      padding: cameraState.padding,
    );
    unawaited(persistLastCamera(cameraState));
  }

  void _updateCompassRotation(
    double bearing, {
    required bool Function() isMounted,
  }) {
    final next = -bearing * math.pi / 180.0;
    if ((next - compassRotation.value).abs() < 0.001) return;
    if (!isMounted()) return;
    compassRotation.value = next;
  }

  Future<void> resetMapBearing(MapboxMap? mapboxMap) async {
    if (mapboxMap == null) return;
    try {
      await mapboxMap.setCamera(CameraOptions(bearing: 0));
    } catch (e) {
      debugPrint('Compass reset error: $e');
    }
  }

  Future<void> fitCameraToRoute(MapboxMap? mapboxMap, RouteEntity route) async {
    if (mapboxMap == null) return;

    final points = route.geometry.coordinates
        .map((pos) => Point(coordinates: pos))
        .toList();
    if (points.isEmpty) return;

    final camera = await mapboxMap.cameraForCoordinatesPadding(
      points,
      CameraOptions(bearing: 0, pitch: 0),
      MbxEdgeInsets(top: 180, left: 40, bottom: 200, right: 40),
      maxZoomLevel,
      null,
    );
    await mapboxMap.setCamera(camera);
  }

  Future<void> focusOnPoi(MapboxMap? mapboxMap, LocationEntity poi) async {
    if (mapboxMap == null) return;
    try {
      await mapboxMap.setCamera(CameraOptions(center: poi.point, zoom: 15.0));
    } catch (e) {
      debugPrint('POI focus error: $e');
    }
  }

  Future<void> lockCameraToCurrentLocation(
    MapboxMap? mapboxMap, {
    required bool Function() isMounted,
  }) async {
    if (mapboxMap == null) return;
    try {
      final pos = await geo.Geolocator.getCurrentPosition();
      if (!isMounted()) return;
      final center = Point(coordinates: Position(pos.longitude, pos.latitude));
      await mapboxMap.flyTo(
        CameraOptions(
          center: center,
          zoom: 17.0,
          pitch: 60.0,
          bearing: pos.heading >= 0 ? pos.heading : null,
        ),
        MapAnimationOptions(duration: 1000, startDelay: 0),
      );
    } catch (e) {
      AppLogger.warning('MapPage: Failed locking camera to location: $e');
    }
  }

  Future<void> followCamera(
    MapboxMap? mapboxMap,
    Point center, {
    required double? bearing,
  }) async {
    if (mapboxMap == null) return;
    try {
      await mapboxMap.flyTo(
        CameraOptions(
          center: center,
          zoom: 17.0,
          pitch: 60.0,
          bearing: bearing,
        ),
        MapAnimationOptions(duration: 800, startDelay: 0),
      );
    } catch (e) {
      AppLogger.warning('MapPage: Failed resetting camera after nav: $e');
    }
  }

  void dispose() {
    isLoadingLocation.dispose();
    compassRotation.dispose();
  }
}
