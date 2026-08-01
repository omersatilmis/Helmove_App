import 'package:equatable/equatable.dart';

import '../../../../content/posts/domain/entities/feed_scope.dart';
import '../../../domain/entities/shared_route_entity.dart';

enum RoutesFeedMode { feed, nearby }

enum RoutesFeedStatus { initial, loading, success, failure }

/// copyWith'te nullable alanları null'a çekebilmek için sentinel.
const Object _undefined = Object();

class RoutesFeedState extends Equatable {
  final RoutesFeedMode mode;
  final RoutesFeedStatus status;

  /// Kapsam filtresi — hem Keşfet hem Yakındakiler modunda geçerli.
  final FeedScope scope;
  final String query;
  final List<SharedRouteEntity> routes;
  final String? error;
  final double? lastLat;
  final double? lastLng;

  // Sayfalama (yalnız feed modunda anlamlı)
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final int totalCount;

  const RoutesFeedState({
    this.mode = RoutesFeedMode.feed,
    this.status = RoutesFeedStatus.initial,
    this.scope = FeedScope.global,
    this.query = '',
    this.routes = const [],
    this.error,
    this.lastLat,
    this.lastLng,
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.totalCount = 0,
  });

  RoutesFeedState copyWith({
    RoutesFeedMode? mode,
    RoutesFeedStatus? status,
    FeedScope? scope,
    String? query,
    List<SharedRouteEntity>? routes,
    Object? error = _undefined,
    Object? lastLat = _undefined,
    Object? lastLng = _undefined,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    int? totalCount,
  }) {
    return RoutesFeedState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      scope: scope ?? this.scope,
      query: query ?? this.query,
      routes: routes ?? this.routes,
      error: error == _undefined ? this.error : error as String?,
      lastLat: lastLat == _undefined ? this.lastLat : lastLat as double?,
      lastLng: lastLng == _undefined ? this.lastLng : lastLng as double?,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      totalCount: totalCount ?? this.totalCount,
    );
  }

  @override
  List<Object?> get props => [
    mode,
    status,
    scope,
    query,
    routes,
    error,
    lastLat,
    lastLng,
    page,
    hasMore,
    isLoadingMore,
    totalCount,
  ];
}
