import '../../domain/entities/route_comment_entity.dart';
import '../../domain/entities/route_owner_entity.dart';
import 'shared_route_model.dart';

class RouteCommentModel extends RouteCommentEntity {
  const RouteCommentModel({
    required super.id,
    required super.routeId,
    required super.user,
    required super.text,
    required super.createdAt,
  });

  factory RouteCommentModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    return RouteCommentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      routeId: (json['routeId'] as num?)?.toInt() ?? 0,
      user: userJson is Map
          ? RouteOwnerModel.fromJson(Map<String, dynamic>.from(userJson))
          : const RouteOwnerEntity(id: 0, displayName: 'Sürücü'),
      text: json['text']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}
