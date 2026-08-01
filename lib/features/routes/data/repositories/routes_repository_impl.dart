import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../content/posts/domain/entities/feed_scope.dart';
import '../../domain/entities/route_comment_entity.dart';
import '../../domain/entities/shared_route_entity.dart';
import '../../domain/repositories/routes_repository.dart';
import '../api/routes_api.dart';

class RoutesRepositoryImpl implements RoutesRepository {
  final RoutesApi _api;

  RoutesRepositoryImpl(this._api);

  @override
  Future<Either<Failure, SharedRoutesPage>> getSharedRoutes({
    int page = 1,
    int limit = 20,
    RoutesSort sort = RoutesSort.newest,
    String? query,
    double? minKm,
    double? maxKm,
    FeedScope scope = FeedScope.global,
  }) async {
    try {
      final result = await _api.getSharedRoutes(
        page: page,
        limit: limit,
        sort: sort.name,
        query: query,
        minKm: minKm,
        maxKm: maxKm,
        scope: scope.wireValue,
      );
      return Right(
        SharedRoutesPage(
          items: result.items,
          total: result.total,
          page: page,
          hasMore: result.items.length >= limit,
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, List<SharedRouteEntity>>> getNearbyRoutes({
    required double lat,
    required double lng,
    double radiusKm = 100,
    FeedScope scope = FeedScope.global,
  }) async {
    try {
      return Right(
        await _api.getNearbyRoutes(
          lat: lat,
          lng: lng,
          radiusKm: radiusKm,
          scope: scope.wireValue,
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, SharedRouteEntity>> getRouteDetail(int id) async {
    try {
      return Right(await _api.getRouteDetail(id));
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, SharedRouteEntity>> shareRide({
    required int rideId,
    required String title,
    required int stars,
    String? description,
    List<String> photos = const [],
    List<RouteType> routeTypes = const [],
    bool isPublic = true,
    bool showStats = true,
  }) async {
    try {
      return Right(
        await _api.shareRide(
          rideId: rideId,
          title: title,
          stars: stars,
          description: description,
          photos: photos,
          routeTypes: routeTypes.map((t) => t.wireValue).toList(),
          isPublic: isPublic,
          showStats: showStats,
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, SharedRouteEntity>> updateRoute(
    int id, {
    String? title,
    String? description,
    List<String>? photos,
    List<RouteType>? routeTypes,
    bool? isPublic,
    bool? showStats,
  }) async {
    try {
      return Right(
        await _api.updateRoute(
          id,
          title: title,
          description: description,
          photos: photos,
          routeTypes: routeTypes?.map((t) => t.wireValue).toList(),
          isPublic: isPublic,
          showStats: showStats,
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, void>> deleteRoute(int id) async {
    try {
      await _api.deleteRoute(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, void>> setLike(int id, bool liked) async {
    try {
      await _api.setLike(id, liked);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, SharedRoutesPage>> getMyRoutes({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final result = await _api.getMyRoutes(page: page, limit: limit);
      return Right(
        SharedRoutesPage(
          items: result.items,
          total: result.total,
          page: page,
          hasMore: result.items.length >= limit,
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, RouteCommentsPage>> getComments(
    int routeId, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final result = await _api.getComments(routeId, page: page, limit: limit);
      return Right(
        RouteCommentsPage(
          items: result.items,
          total: result.total,
          page: page,
          hasMore: result.items.length >= limit,
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, RouteCommentEntity>> addComment(
    int routeId,
    String text,
  ) async {
    try {
      return Right(await _api.addComment(routeId, text));
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  @override
  Future<Either<Failure, void>> deleteComment(
    int routeId,
    int commentId,
  ) async {
    try {
      await _api.deleteComment(routeId, commentId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_message(e)));
    }
  }

  String _message(Object e) =>
      e.toString().replaceFirst('Exception: ', '');
}
