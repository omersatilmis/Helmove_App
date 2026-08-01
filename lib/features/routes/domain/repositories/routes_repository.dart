import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../content/posts/domain/entities/feed_scope.dart';
import '../entities/route_comment_entity.dart';
import '../entities/shared_route_entity.dart';

/// Feed sıralaması. Faz 2'de `popular` aktifleşir.
enum RoutesSort { newest, popular }

/// Sayfalı feed sonucu.
class SharedRoutesPage {
  final List<SharedRouteEntity> items;
  final int total;
  final int page;
  final bool hasMore;

  const SharedRoutesPage({
    required this.items,
    required this.total,
    required this.page,
    required this.hasMore,
  });
}

abstract class RoutesRepository {
  /// [scope] anasayfa feed'iyle aynı kapsam filtresi (global/ülkem/arkadaşlar/
  /// rotalarım) — `mine` kendi private rotalarını da içerir.
  Future<Either<Failure, SharedRoutesPage>> getSharedRoutes({
    int page,
    int limit,
    RoutesSort sort,
    String? query,
    double? minKm,
    double? maxKm,
    FeedScope scope,
  });

  Future<Either<Failure, List<SharedRouteEntity>>> getNearbyRoutes({
    required double lat,
    required double lng,
    double radiusKm,
    FeedScope scope,
  });

  Future<Either<Failure, SharedRouteEntity>> getRouteDetail(int id);

  /// Kayıtlı bir sürüşü rota olarak paylaşır. Aynı ride ikinci kez
  /// paylaşılırsa backend 409 döner → [Failure.message] kullanıcıya gösterilir.
  /// [stars] sahibin rotasına verdiği puan (1-5, zorunlu) — yalnızca paylaşım
  /// anında verilir, sonradan değiştirilemez.
  Future<Either<Failure, SharedRouteEntity>> shareRide({
    required int rideId,
    required String title,
    required int stars,
    String? description,
    List<String> photos,
    List<RouteType> routeTypes,
    bool isPublic,
    bool showStats,
  });

  /// Sahibi rota metaverisini düzenler (PATCH — geometri değişmez);
  /// güncel rota DTO'su döner. null parametre = alan değişmez.
  Future<Either<Failure, SharedRouteEntity>> updateRoute(
    int id, {
    String? title,
    String? description,
    List<String>? photos,
    List<RouteType>? routeTypes,
    bool? isPublic,
    bool? showStats,
  });

  Future<Either<Failure, void>> deleteRoute(int id);

  /// true → beğen, false → beğeniyi geri al.
  Future<Either<Failure, void>> setLike(int id, bool liked);

  Future<Either<Failure, SharedRoutesPage>> getMyRoutes({int page, int limit});

  // ── Yorumlar ────────────────────────────────────────────────────────────

  /// Rota yorumları (en yeni en üstte, sayfalı).
  Future<Either<Failure, RouteCommentsPage>> getComments(
    int routeId, {
    int page,
    int limit,
  });

  /// Yorum ekler; backend oluşturulan yorumu döner.
  Future<Either<Failure, RouteCommentEntity>> addComment(
    int routeId,
    String text,
  );

  /// Yorumu siler — yalnızca yorumun sahibi veya rotanın sahibi.
  Future<Either<Failure, void>> deleteComment(int routeId, int commentId);
}

/// Sayfalı yorum sonucu.
class RouteCommentsPage {
  final List<RouteCommentEntity> items;
  final int total;
  final int page;
  final bool hasMore;

  const RouteCommentsPage({
    required this.items,
    required this.total,
    required this.page,
    required this.hasMore,
  });
}
