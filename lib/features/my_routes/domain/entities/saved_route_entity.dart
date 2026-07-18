/// Ara nokta. Backend wire adı: `waypoints[{lat, lng, name}]`.
class SavedRouteStop {
  final double lat;
  final double lng;
  final String? label;

  const SavedRouteStop({required this.lat, required this.lng, this.label});

  Map<String, dynamic> toApiJson() => {
        'lat': lat,
        'lng': lng,
        if (label != null && label!.isNotEmpty) 'name': label,
      };

  factory SavedRouteStop.fromApi(Map<String, dynamic> j) => SavedRouteStop(
        lat: (j['lat'] as num?)?.toDouble() ?? 0,
        lng: (j['lng'] as num?)?.toDouble() ?? 0,
        label: j['name'] as String?,
      );
}

/// Kaydedilen/planlanan kişisel rota — backend `/api/saved-routes` kaynağı
/// (Docs/SavedRoutes-API.md). SharedRoute'tan (public rotalar) farklıdır:
/// tamamen kişiseldir, yalnız sahibi erişir.
class SavedRouteEntity {
  /// Backend PK. Henüz kaydedilmemiş taslakta 0.
  final int id;
  final String? name;
  final String startLabel;
  final double startLat;
  final double startLng;
  final String endLabel;
  final double endLat;
  final double endLng;
  final List<SavedRouteStop> stops;

  /// Encoded polyline6 (route planner çıktısı). Backend `polyline`.
  final String routeGeometry;
  final double distanceMeters;
  final int durationSeconds;
  final DateTime savedAt;

  /// Backend'in polyline'dan ürettiği Mapbox Static Images URL'i (null olabilir).
  final String? routeImageUrl;

  const SavedRouteEntity({
    required this.id,
    this.name,
    required this.startLabel,
    required this.startLat,
    required this.startLng,
    required this.endLabel,
    required this.endLat,
    required this.endLng,
    this.stops = const [],
    required this.routeGeometry,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.savedAt,
    this.routeImageUrl,
  });

  double get distanceKm => distanceMeters / 1000.0;

  String get distanceFormatted => distanceKm >= 10
      ? '${distanceKm.toStringAsFixed(0)} km'
      : '${distanceKm.toStringAsFixed(1)} km';

  String get durationFormatted {
    final h = durationSeconds ~/ 3600;
    final m = (durationSeconds % 3600) ~/ 60;
    if (h > 0) return '${h}s ${m}dk';
    return '${m}dk';
  }

  String get routeLabel => '$startLabel → $endLabel';

  /// Kart başlığı: kullanıcı isim verdiyse o, yoksa "başlangıç → bitiş".
  String get displayTitle =>
      (name != null && name!.trim().isNotEmpty) ? name! : routeLabel;

  /// Backend yanıt objesi (ham JSON, zarf yok — SavedRoutes-API.md).
  factory SavedRouteEntity.fromApi(Map<String, dynamic> j) => SavedRouteEntity(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name'] as String?,
        startLabel: j['startName'] as String? ?? '',
        startLat: (j['startLat'] as num?)?.toDouble() ?? 0,
        startLng: (j['startLng'] as num?)?.toDouble() ?? 0,
        endLabel: j['endName'] as String? ?? '',
        endLat: (j['endLat'] as num?)?.toDouble() ?? 0,
        endLng: (j['endLng'] as num?)?.toDouble() ?? 0,
        stops: (j['waypoints'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .map((e) => SavedRouteStop.fromApi(Map<String, dynamic>.from(e)))
            .toList(),
        routeGeometry: j['polyline'] as String? ?? '',
        distanceMeters:
            ((j['distanceKm'] as num?)?.toDouble() ?? 0) * 1000.0,
        durationSeconds:
            (((j['durationMinutes'] as num?)?.toDouble() ?? 0) * 60).round(),
        savedAt: DateTime.tryParse(j['createdAt'] as String? ?? '')
                ?.toLocal() ??
            DateTime.now(),
        routeImageUrl: j['routeImageUrl'] as String?,
      );

  /// POST /api/saved-routes gövdesi.
  Map<String, dynamic> toCreateJson() => {
        if (name != null && name!.trim().isNotEmpty) 'name': name,
        'startLat': startLat,
        'startLng': startLng,
        'startName': startLabel,
        'endLat': endLat,
        'endLng': endLng,
        'endName': endLabel,
        if (stops.isNotEmpty)
          'waypoints': stops.map((s) => s.toApiJson()).toList(),
        if (routeGeometry.isNotEmpty) 'polyline': routeGeometry,
        'distanceKm': distanceMeters / 1000.0,
        'durationMinutes': (durationSeconds / 60).round(),
      };
}
