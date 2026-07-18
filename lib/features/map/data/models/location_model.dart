import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../domain/entities/location_entity.dart';

class LocationModel extends LocationEntity {
  const LocationModel({
    required super.point,
    required super.label,
    super.id,
    super.placeName,
    super.subtitle,
    super.country,
    super.context,
  });

  // Mapbox Geocoding v6 response formatı:
  // feature['properties']['coordinates'] → {longitude, latitude}
  // feature['properties']['name'] → kısa yer adı
  // feature['properties']['full_address'] / 'place_formatted' → tam adres
  // feature['properties']['mapbox_id'] → id
  // feature['properties']['feature_type'] → 'place', 'district', 'neighborhood', vb.
  // feature['properties']['context'] → Map<String, dynamic> (dizi değil)
  factory LocationModel.fromJson(Map<String, dynamic> json) {
    final properties = (json['properties'] as Map?)?.cast<String, dynamic>() ?? {};
    final coordsMap = (properties['coordinates'] as Map?)?.cast<String, dynamic>() ?? {};

    final lng = (coordsMap['longitude'] as num?)?.toDouble() ?? 0.0;
    final lat = (coordsMap['latitude'] as num?)?.toDouble() ?? 0.0;

    final name = properties['name'] as String?;
    final fullAddress = properties['full_address'] as String?;
    final placeFormatted = properties['place_formatted'] as String?;
    final mapboxId = properties['mapbox_id'] as String? ?? '';
    final featureType = properties['feature_type'] as String? ?? '';
    final contextMap = (properties['context'] as Map?)?.cast<String, dynamic>() ?? {};

    final contextList = _parseContext(contextMap);
    final country = _extractCountry(contextMap);

    final label = _resolveLabel(
      fullAddress: fullAddress,
      placeFormatted: placeFormatted,
      name: name,
      lat: lat,
      lng: lng,
    );

    final fallbackSubtitle = _buildDefaultSubtitle(
      name,
      fullAddress ?? placeFormatted,
      contextList,
      country,
    );

    final subtitle = _buildSmartSubtitle(
      featureType: featureType,
      context: contextMap,
      country: country,
      label: label,
      fallback: fallbackSubtitle,
    );

    return LocationModel(
      point: Point(coordinates: Position(lng, lat)),
      label: label,
      id: mapboxId,
      placeName: name,
      subtitle: subtitle,
      country: country,
      context: contextList,
    );
  }

  static String? _buildSmartSubtitle({
    required String featureType,
    required Map<String, dynamic> context,
    required String? country,
    required String label,
    required String? fallback,
  }) {
    if (featureType == 'place' || featureType == 'region' || featureType == 'country') {
      final isStateRequired = country == 'Germany' ||
          country == 'Almanya' ||
          country == 'USA' ||
          country == 'United States' ||
          country == 'Amerika Birleşik Devletleri';
      if (isStateRequired) {
        final region = _findInContext(context, 'region');
        if (region != null) {
          return country != null ? '$region, $country' : region;
        }
      }
      return country;
    } else if (featureType == 'district') {
      final city = _findInContext(context, 'place') ?? _findInContext(context, 'region');
      if (city != null) {
        return country != null ? '$city, $country' : city;
      }
      return country;
    } else if (featureType == 'neighborhood' ||
        featureType == 'locality' ||
        featureType == 'postcode') {
      final district = _findInContext(context, 'district');
      final city = _findInContext(context, 'place') ?? _findInContext(context, 'region');
      final parts = <String>[];
      if (district != null) parts.add(district);
      if (city != null && city != district) parts.add(city);
      if (country != null) parts.add(country);
      if (parts.isNotEmpty) return parts.join(', ');
      return fallback;
    }
    return fallback;
  }

  static String? _findInContext(Map<String, dynamic> context, String type) {
    final entry = (context[type] as Map?)?.cast<String, dynamic>();
    final name = entry?['name'] as String?;
    return name?.trim().isNotEmpty == true ? name!.trim() : null;
  }

  static String? _buildDefaultSubtitle(
    String? name,
    String? fullAddress,
    List<String>? context,
    String? country,
  ) {
    final full = fullAddress?.trim();
    final short = name?.trim();

    if (full != null && full.isNotEmpty && short != null && short.isNotEmpty) {
      if (full.startsWith(short)) {
        var remainder = full.substring(short.length).trim();
        if (remainder.startsWith(',')) {
          remainder = remainder.substring(1).trim();
        }
        if (remainder.isNotEmpty) return remainder;
      }
    }

    if (context != null && context.isNotEmpty) {
      return context.take(3).join(', ');
    }

    return country?.trim().isNotEmpty == true ? country!.trim() : null;
  }

  static String _resolveLabel({
    required String? fullAddress,
    required String? placeFormatted,
    required String? name,
    required double lat,
    required double lng,
  }) {
    final full = (fullAddress ?? placeFormatted)?.trim();
    if (full != null && full.isNotEmpty) return full;
    final short = name?.trim();
    if (short != null && short.isNotEmpty) return short;
    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  // v6'da context bir Map — her key ('country', 'region', 'place', vb.) bir obje.
  // Küçükten büyüğe: neighborhood → district → place → region → country.
  static List<String>? _parseContext(Map<String, dynamic> context) {
    const keys = ['neighborhood', 'locality', 'district', 'place', 'region', 'country'];
    final items = <String>[];
    for (final key in keys) {
      final text = _findInContext(context, key);
      if (text != null) items.add(text);
    }
    return items.isEmpty ? null : items;
  }

  static String? _extractCountry(Map<String, dynamic> context) {
    return _findInContext(context, 'country');
  }
}
