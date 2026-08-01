import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class LocationEntity {
  /// Haritada elle se\u00e7ilen nokta i\u00e7in sentinel etiket.
  ///
  /// \u00c7EVR\u0130LMEZ: kaydedilmi\u015f rotalarda diske yaz\u0131l\u0131yor ve
  /// `MapBloc._isGenericLabel` bu de\u011fere g\u00f6re karar veriyor. Ekranda
  /// g\u00f6sterirken `LocationLabelL10n.displayLabel` kullan\u0131l\u0131r.
  static const selectedLocationLabel = 'Se\u00e7ili Konum';

  /// Yeniden rota al\u0131n\u0131rken kullan\u0131c\u0131n\u0131n anl\u0131k GPS konumu i\u00e7in sentinel etiket.
  /// [selectedLocationLabel] ile ayn\u0131 gerek\u00e7eyle \u00c7EVR\u0130LMEZ.
  static const currentLocationLabel = 'Konumun';

  final Point point;
  final String label;
  final String? id;
  final String? placeName;
  final String? subtitle;
  final String? country;
  final List<String>? context;

  const LocationEntity({
    required this.point,
    required this.label,
    this.id,
    this.placeName,
    this.subtitle,
    this.country,
    this.context,
  });

  LocationEntity copyWith({
    Point? point,
    String? label,
    String? id,
    String? placeName,
    String? subtitle,
    String? country,
    List<String>? context,
  }) {
    return LocationEntity(
      point: point ?? this.point,
      label: label ?? this.label,
      id: id ?? this.id,
      placeName: placeName ?? this.placeName,
      subtitle: subtitle ?? this.subtitle,
      country: country ?? this.country,
      context: context ?? this.context,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationEntity &&
          runtimeType == other.runtimeType &&
          point.coordinates.lng == other.point.coordinates.lng &&
          point.coordinates.lat == other.point.coordinates.lat &&
          label == other.label &&
          id == other.id &&
          placeName == other.placeName &&
          subtitle == other.subtitle &&
          country == other.country &&
          listEquals(context, other.context);

  @override
  int get hashCode => Object.hash(
        point.coordinates.lng,
        point.coordinates.lat,
        label,
        id,
        placeName,
        subtitle,
        country,
        context == null ? null : Object.hashAll(context!),
      );
}
