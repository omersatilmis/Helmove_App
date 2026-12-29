import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../domain/entities/location_entity.dart';

/// Harita tıklamasından POI / yerleşim özelliği seçme sonucu.
class MapPickedFeature {
  final LocationEntity location;
  final bool preferReverseGeocode;
  final List<String>? reverseGeocodeTypes;

  const MapPickedFeature({
    required this.location,
    this.preferReverseGeocode = false,
    this.reverseGeocodeTypes,
  });
}

/// Haritaya dokunulan noktadan POI veya yer etiketi çözer.
Future<MapPickedFeature?> pickFeatureAtMapTap(
  MapboxMap mapboxMap,
  Point tapPoint,
) async {
  final screenCoord = await mapboxMap.pixelForCoordinate(tapPoint);

  final poiFeature = await _queryRenderedFeature(
    mapboxMap,
    screenCoord,
    const ['poi-label', 'transit-label', 'road-label'],
  );

  if (poiFeature != null) {
    final location = _buildLocationFromFeature(
      poiFeature,
      fallbackPoint: tapPoint,
    );
    if (location != null) {
      return MapPickedFeature(location: location);
    }
    return null;
  }

  final placeFeature = await _queryRenderedFeature(
    mapboxMap,
    screenCoord,
    const [
      'place-label',
      'locality-label',
      'neighborhood-label',
      'settlement-subdivision-label',
      'hamlet-label',
      'settlement-major-label',
      'settlement-minor-label',
      'natural-point-label',
      'water-point-label',
    ],
  );

  if (placeFeature == null) return null;

  final location = _buildLocationFromFeature(
    placeFeature,
    fallbackPoint: tapPoint,
  );
  if (location == null) return null;

  final props = placeFeature['properties'] as Map?;
  final type = props?['type'] as String? ?? props?['class'] as String?;

  List<String>? geocodeTypes;
  if (type == 'district') {
    geocodeTypes = ['district', 'place', 'region', 'country'];
  } else if (type == 'neighborhood' ||
      type == 'suburb' ||
      type == 'locality') {
    geocodeTypes = [
      'neighborhood',
      'locality',
      'district',
      'place',
      'region',
      'country',
    ];
  } else if (type == 'settlement' || type == 'city' || type == 'place') {
    geocodeTypes = ['place', 'region', 'country'];
  }

  return MapPickedFeature(
    location: location,
    preferReverseGeocode: true,
    reverseGeocodeTypes: geocodeTypes,
  );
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
  final Map? feature = queriedRenderedFeature?.queriedFeature?.feature as Map?;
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

  var point = fallbackPoint;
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

  final type = props['type'] as String? ?? props['class'] as String?;

  var canIncludeNeighborhood = true;
  var canIncludeDistrict = true;
  const canIncludePlace = true;
  const canIncludeRegion = true;

  if (type == 'district') {
    canIncludeNeighborhood = false;
    canIncludeDistrict = false;
  } else if (type == 'neighborhood' ||
      type == 'suburb' ||
      type == 'locality') {
    canIncludeNeighborhood = false;
  }

  void add(String key, bool allowed) {
    if (!allowed) return;
    final value = props[key];
    if (value is String && value.trim().isNotEmpty) {
      final trimmed = value.trim();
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

  final hasPlace = parts.any((p) => p.isNotEmpty);
  final isGeneralPlace =
      type != null &&
      (type == 'district' ||
          type == 'neighborhood' ||
          type == 'suburb' ||
          type == 'locality');

  add('region', canIncludeRegion && (!isGeneralPlace || !hasPlace));
  add('country', !isGeneralPlace || !hasPlace);

  return parts.isEmpty ? null : parts;
}
