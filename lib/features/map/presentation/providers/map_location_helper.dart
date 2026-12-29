import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/utils/app_logger.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/usecases/reverse_geocode_usecase.dart';

/// GPS konumunu alır (`8 sn` timeout + `getLastKnownPosition()` fallback),
/// reverse geocode dener; başarısız olursa koordinat etiketi ile döner.
/// Servis veya izin yoksa `null` döner.
Future<LocationEntity?> fetchCurrentGpsLocation(
  ReverseGeocodeUseCase reverseGeocode,
) async {
  try {
    final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    final permission = await geo.Geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied ||
        permission == geo.LocationPermission.deniedForever) {
      return null;
    }

    geo.Position? position;
    try {
      position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } catch (_) {
      // Kapalı alanda yüksek doğruluk zaman aşımına uğrarsa son bilinen konuma düş.
      position = await geo.Geolocator.getLastKnownPosition();
    }
    if (position == null) return null;

    final point = Point(
      coordinates: Position(position.longitude, position.latitude),
    );

    LocationEntity? location;
    try {
      location = await reverseGeocode(point);
    } catch (e) {
      AppLogger.warning('MapBloc reverse geocode fallback failed: $e');
    }

    return location ??
        LocationEntity(
          point: point,
          label:
              '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}',
        );
  } catch (_) {
    return null;
  }
}
