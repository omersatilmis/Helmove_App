import 'route_owner_entity.dart';

/// Paylaşılan rotaya yapılan yorum. Sözleşme: docs/backend_shared_routes_spec.md
class RouteCommentEntity {
  final int id;
  final int routeId;

  /// Yorumu yazan kullanıcı (riderStats her zaman null gelir).
  final RouteOwnerEntity user;
  final String text;
  final DateTime createdAt;

  const RouteCommentEntity({
    required this.id,
    required this.routeId,
    required this.user,
    required this.text,
    required this.createdAt,
  });
}
