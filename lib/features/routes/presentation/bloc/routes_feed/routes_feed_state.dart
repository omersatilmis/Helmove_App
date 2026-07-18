import 'package:equatable/equatable.dart';

import '../../../domain/entities/shared_route_entity.dart';
import '../../../domain/repositories/routes_repository.dart';
import 'routes_feed_event.dart';

enum RoutesFeedMode { feed, nearby }

enum RoutesFeedStatus { initial, loading, success, failure }

/// copyWith'te nullable alanları null'a çekebilmek için sentinel.
const Object _undefined = Object();

class RoutesFeedState extends Equatable {
  final RoutesFeedMode mode;
  final RoutesFeedStatus status;
  final String query;
  final RouteDistanceFilter distanceFilter;
  final RoutesSort sort;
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
    this.query = '',
    this.distanceFilter = RouteDistanceFilter.any,
    this.sort = RoutesSort.newest,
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
    String? query,
    RouteDistanceFilter? distanceFilter,
    RoutesSort? sort,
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
      query: query ?? this.query,
      distanceFilter: distanceFilter ?? this.distanceFilter,
      sort: sort ?? this.sort,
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
    query,
    distanceFilter,
    sort,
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
