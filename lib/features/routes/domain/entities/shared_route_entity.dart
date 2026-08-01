import 'route_owner_entity.dart';

/// Rota tipi (backend RouteType enum'u, wire: lowercase).
///
/// Ekranda gösterilen ad için `RouteTypeL10n.labelOf` kullanılır — etiket
/// entity'de tutulmaz, çünkü aktif dile göre değişir.
enum RouteType {
  forest('forest'),
  slope('slope'),
  mountain('mountain'),
  city('city'),
  speed('speed');

  final String wireValue;
  const RouteType(this.wireValue);

  static RouteType? fromWire(String? raw) {
    final v = raw?.toLowerCase().trim();
    for (final t in RouteType.values) {
      if (t.wireValue == v) return t;
    }
    return null;
  }
}

/// Paylaşılan rota — kullanıcının kaydettiği sürüşten (ride) paylaşım anında
/// alınan SNAPSHOT. Ride silinse bile yaşamaya devam eder.
///
/// Feed listesinde hafif hali gelir (polyline ve owner.riderStats null);
/// detay endpoint'i tam halini döner. Ayrı summary sınıfı tutulmaz.
///
/// [showStats] false ise backend sahibi dışındakilere avgSpeedKmh/maxSpeedKmh
/// alanlarını null döner — UI zaten nullable olduğundan otomatik gizlenir.
class SharedRouteEntity {
  final int id;
  final int? sourceRideId;
  final String title;
  final String? description;

  // Ride'dan snapshot
  final double distanceKm;
  final int durationSeconds;
  final double? avgSpeedKmh;
  final double? maxSpeedKmh;
  final String? startCity;
  final String? endCity;
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;

  /// polyline6 (simplified) — yalnızca detayda dolu.
  final String? polyline;

  /// Backend'in ürettiği Mapbox Static Images URL'i.
  final String? routeImageUrl;
  final DateTime createdAt;

  final RouteOwnerEntity owner;

  /// Kullanıcının eklediği foto URL'leri.
  final List<String> photos;

  /// Rota tipleri (dağ/hız/orman...).
  final List<RouteType> routeTypes;

  final bool isPublic;
  final bool showStats;

  // Sayaçlar + istek yapan kullanıcıya göre durum
  final int likeCount;
  final int commentCount;
  final int riddenCount;
  final bool likedByMe;

  // Yıldız değerlendirme
  final double? averageRating;
  final int ratingCount;
  final int? myRating;

  const SharedRouteEntity({
    required this.id,
    this.sourceRideId,
    required this.title,
    this.description,
    required this.distanceKm,
    required this.durationSeconds,
    this.avgSpeedKmh,
    this.maxSpeedKmh,
    this.startCity,
    this.endCity,
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    this.polyline,
    this.routeImageUrl,
    required this.createdAt,
    required this.owner,
    this.photos = const [],
    this.routeTypes = const [],
    this.isPublic = true,
    this.showStats = true,
    this.likeCount = 0,
    this.commentCount = 0,
    this.riddenCount = 0,
    this.likedByMe = false,
    this.averageRating,
    this.ratingCount = 0,
    this.myRating,
  });

  // RideEntity ile aynı format kuralları (görsel tutarlılık).
  Duration get duration => Duration(seconds: durationSeconds);

  String get durationFormatted {
    final h = duration.inHours;
    final m = duration.inMinutes.remainder(60);
    if (h > 0) return '${h}s ${m}dk';
    return '${m}dk';
  }

  String get distanceFormatted => distanceKm >= 10
      ? '${distanceKm.toStringAsFixed(0)} km'
      : '${distanceKm.toStringAsFixed(1)} km';

  String get routeLabel {
    if (startCity != null && endCity != null && startCity != endCity) {
      return '$startCity → $endCity';
    }
    return startCity ?? endCity ?? '';
  }

  SharedRouteEntity copyWith({
    int? likeCount,
    bool? likedByMe,
    int? commentCount,
    double? averageRating,
    int? ratingCount,
    int? myRating,
  }) {
    return SharedRouteEntity(
      id: id,
      sourceRideId: sourceRideId,
      title: title,
      description: description,
      distanceKm: distanceKm,
      durationSeconds: durationSeconds,
      avgSpeedKmh: avgSpeedKmh,
      maxSpeedKmh: maxSpeedKmh,
      startCity: startCity,
      endCity: endCity,
      startLat: startLat,
      startLng: startLng,
      endLat: endLat,
      endLng: endLng,
      polyline: polyline,
      routeImageUrl: routeImageUrl,
      createdAt: createdAt,
      owner: owner,
      photos: photos,
      routeTypes: routeTypes,
      isPublic: isPublic,
      showStats: showStats,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      riddenCount: riddenCount,
      likedByMe: likedByMe ?? this.likedByMe,
      averageRating: averageRating ?? this.averageRating,
      ratingCount: ratingCount ?? this.ratingCount,
      myRating: myRating ?? this.myRating,
    );
  }
}
