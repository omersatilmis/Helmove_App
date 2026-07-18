import '../../domain/entities/route_owner_entity.dart';
import '../../domain/entities/shared_route_entity.dart';

class SharedRouteModel extends SharedRouteEntity {
  const SharedRouteModel({
    required super.id,
    super.sourceRideId,
    required super.title,
    super.description,
    required super.distanceKm,
    required super.durationSeconds,
    super.avgSpeedKmh,
    super.maxSpeedKmh,
    super.startCity,
    super.endCity,
    required super.startLat,
    required super.startLng,
    required super.endLat,
    required super.endLng,
    super.polyline,
    super.routeImageUrl,
    required super.createdAt,
    required super.owner,
    super.photos,
    super.routeTypes,
    super.isPublic,
    super.showStats,
    super.likeCount,
    super.commentCount,
    super.riddenCount,
    super.likedByMe,
    super.averageRating,
    super.ratingCount,
    super.myRating,
  });

  factory SharedRouteModel.fromJson(Map<String, dynamic> json) {
    final ownerJson = json['owner'];
    return SharedRouteModel(
      id: _toInt(json['id']) ?? 0,
      sourceRideId: _toInt(json['sourceRideId']),
      title: json['title']?.toString() ?? '',
      description: _toNullableString(json['description']),
      distanceKm: _toDouble(json['distanceKm']) ?? 0,
      durationSeconds: _toInt(json['durationSeconds']) ?? 0,
      avgSpeedKmh: _toDouble(json['avgSpeedKmh']),
      maxSpeedKmh: _toDouble(json['maxSpeedKmh']),
      startCity: _toNullableString(json['startCity']),
      endCity: _toNullableString(json['endCity']),
      startLat: _toDouble(json['startLat']) ?? 0,
      startLng: _toDouble(json['startLng']) ?? 0,
      endLat: _toDouble(json['endLat']) ?? 0,
      endLng: _toDouble(json['endLng']) ?? 0,
      polyline: _toNullableString(json['polyline']),
      routeImageUrl: _toNullableString(json['routeImageUrl']),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      owner: ownerJson is Map
          ? RouteOwnerModel.fromJson(Map<String, dynamic>.from(ownerJson))
          : const RouteOwnerEntity(id: 0, displayName: 'Sürücü'),
      photos: json['photos'] is List
          ? (json['photos'] as List)
              .map((e) => e?.toString() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      routeTypes: json['routeTypes'] is List
          ? (json['routeTypes'] as List)
              .map((e) => RouteType.fromWire(e?.toString()))
              .whereType<RouteType>()
              .toList()
          : const [],
      isPublic: json['isPublic'] != false,
      showStats: json['showStats'] != false,
      likeCount: _toInt(json['likeCount']) ?? 0,
      commentCount: _toInt(json['commentCount']) ?? 0,
      riddenCount: _toInt(json['riddenCount']) ?? 0,
      likedByMe: json['likedByMe'] == true,
      averageRating: _toDouble(json['averageRating']),
      ratingCount: _toInt(json['ratingCount']) ?? 0,
      myRating: _toInt(json['myRating']),
    );
  }
}

class RouteOwnerModel extends RouteOwnerEntity {
  const RouteOwnerModel({
    required super.id,
    required super.displayName,
    super.avatarUrl,
    super.riderStats,
  });

  factory RouteOwnerModel.fromJson(Map<String, dynamic> json) {
    final statsJson = json['riderStats'];
    return RouteOwnerModel(
      id: _toInt(json['id']) ?? 0,
      displayName: json['displayName']?.toString() ??
          json['fullName']?.toString() ??
          json['username']?.toString() ??
          'Sürücü',
      avatarUrl: _toNullableString(
        json['avatarUrl'] ?? json['profilePictureUrl'],
      ),
      riderStats: statsJson is Map
          ? RiderStats(
              totalSharedRoutes:
                  _toInt(statsJson['totalSharedRoutes']) ?? 0,
              totalRides: _toInt(statsJson['totalRides']) ?? 0,
              totalDistanceKm:
                  _toDouble(statsJson['totalDistanceKm']) ?? 0,
            )
          : null,
    );
  }
}

int? _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '');
}

double? _toDouble(dynamic v) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '');
}

String? _toNullableString(dynamic v) {
  final text = v?.toString().trim();
  if (text == null || text.isEmpty || text == 'null') return null;
  return text;
}
