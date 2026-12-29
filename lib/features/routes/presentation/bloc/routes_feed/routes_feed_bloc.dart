import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../domain/entities/shared_route_entity.dart';
import '../../../domain/repositories/routes_repository.dart';
import 'routes_feed_event.dart';
import 'routes_feed_state.dart';

/// [Rotalar] Paylaşılan rotalar feed'i — arama + kapsam (scope) + Keşfet/
/// Yakındakiler modu. Kapsam her iki modda da isteğe eklenir.
///
/// DiscoverRidesBloc deseni: tek state + copyWith, debounce'lu arama, sayfalı
/// sonsuz kaydırma, nearby konumu UI'dan gelir (bloc Geolocator'a bağlı değil).
class RoutesFeedBloc extends Bloc<RoutesFeedEvent, RoutesFeedState> {
  final RoutesRepository _repository;
  final Set<int> _likeInFlightRouteIds = <int>{};

  /// "Yakındakiler" için yarıçap. Motosikletle günübirlik gidilebilir mesafe
  /// esas alındı; 100 km büyük şehirlerin hemen dışını bile eliyordu.
  static const double _nearbyRadiusKm = 150;

  RoutesFeedBloc(this._repository) : super(const RoutesFeedState()) {
    on<RoutesQueryChanged>(
      _onQuery,
      transformer: (events, mapper) => events
          .debounceTime(const Duration(milliseconds: 400))
          .switchMap(mapper),
    );
    on<RoutesScopeChanged>(_onScope);
    on<RoutesModeChanged>(_onMode);
    on<RoutesNearbyRequested>(_onNearby);
    on<RoutesRefreshed>(_onRefresh);
    on<RoutesLoadMoreRequested>(_onLoadMore);
    on<RoutesToggleLike>(_onToggleLike);
    on<RoutesLocalRouteUpdated>(_onLocalRouteUpdated);
  }

  Future<void> _onQuery(
    RoutesQueryChanged event,
    Emitter<RoutesFeedState> emit,
  ) async {
    emit(state.copyWith(query: event.query, mode: RoutesFeedMode.feed));
    await _loadFeed(emit);
  }

  /// Kapsam değişti — aktif mod korunur, liste (feed veya nearby) baştan yüklenir.
  Future<void> _onScope(
    RoutesScopeChanged event,
    Emitter<RoutesFeedState> emit,
  ) async {
    if (event.scope == state.scope) return;
    emit(state.copyWith(scope: event.scope));
    await _reload(emit);
  }

  Future<void> _onMode(
    RoutesModeChanged event,
    Emitter<RoutesFeedState> emit,
  ) async {
    final mode = event.nearby ? RoutesFeedMode.nearby : RoutesFeedMode.feed;
    emit(state.copyWith(mode: mode));
    if (mode == RoutesFeedMode.feed) {
      await _loadFeed(emit);
    }
    // nearby moduna geçişte konum UI'dan RoutesNearbyRequested ile gelir.
  }

  Future<void> _onNearby(
    RoutesNearbyRequested event,
    Emitter<RoutesFeedState> emit,
  ) async {
    emit(
      state.copyWith(
        mode: RoutesFeedMode.nearby,
        lastLat: event.latitude,
        lastLng: event.longitude,
      ),
    );
    await _loadNearby(emit, event.latitude, event.longitude);
  }

  Future<void> _onRefresh(
    RoutesRefreshed event,
    Emitter<RoutesFeedState> emit,
  ) async {
    await _reload(emit);
  }

  Future<void> _reload(Emitter<RoutesFeedState> emit) async {
    if (state.mode == RoutesFeedMode.nearby) {
      final lat = state.lastLat;
      final lng = state.lastLng;
      if (lat != null && lng != null) {
        await _loadNearby(emit, lat, lng);
      }
    } else {
      await _loadFeed(emit);
    }
  }

  Future<void> _loadFeed(Emitter<RoutesFeedState> emit) async {
    emit(
      state.copyWith(
        status: RoutesFeedStatus.loading,
        error: null,
        isLoadingMore: false,
      ),
    );
    final result = await _repository.getSharedRoutes(
      page: 1,
      // Sıralama/mesafe filtreleri UI'dan kaldırıldı: feed her zaman en yeniden.
      sort: RoutesSort.newest,
      query: state.query.isEmpty ? null : state.query,
      scope: state.scope,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: RoutesFeedStatus.failure,
          error: failure.message,
        ),
      ),
      (res) => emit(
        state.copyWith(
          status: RoutesFeedStatus.success,
          routes: res.items,
          page: res.page,
          hasMore: res.hasMore,
          totalCount: res.total,
          isLoadingMore: false,
        ),
      ),
    );
  }

  Future<void> _onLoadMore(
    RoutesLoadMoreRequested event,
    Emitter<RoutesFeedState> emit,
  ) async {
    if (state.mode != RoutesFeedMode.feed) return;
    if (!state.hasMore || state.isLoadingMore) return;
    if (state.status == RoutesFeedStatus.loading) return;

    emit(state.copyWith(isLoadingMore: true));
    final result = await _repository.getSharedRoutes(
      page: state.page + 1,
      // Sıralama/mesafe filtreleri UI'dan kaldırıldı: feed her zaman en yeniden.
      sort: RoutesSort.newest,
      query: state.query.isEmpty ? null : state.query,
      scope: state.scope,
    );
    result.fold(
      // Hata olursa liste korunur, spinner kapanır (tekrar denenebilir).
      (failure) => emit(state.copyWith(isLoadingMore: false)),
      (res) => emit(
        state.copyWith(
          routes: [...state.routes, ...res.items],
          page: res.page,
          hasMore: res.hasMore,
          totalCount: res.total,
          isLoadingMore: false,
        ),
      ),
    );
  }

  Future<void> _loadNearby(
    Emitter<RoutesFeedState> emit,
    double lat,
    double lng,
  ) async {
    emit(state.copyWith(status: RoutesFeedStatus.loading, error: null));
    final result = await _repository.getNearbyRoutes(
      lat: lat,
      lng: lng,
      radiusKm: _nearbyRadiusKm,
      scope: state.scope,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: RoutesFeedStatus.failure,
          error: failure.message,
        ),
      ),
      (routes) => emit(
        state.copyWith(
          status: RoutesFeedStatus.success,
          routes: routes,
          // nearby sayfalı değil → load-more kapalı.
          hasMore: false,
          isLoadingMore: false,
          page: 1,
        ),
      ),
    );
  }

  /// Optimistic beğeni: uçuş kilidi ile çift tıklama yarışını engelle,
  /// başarısız olursa kesin snapshot değerine geri dön.
  Future<void> _onToggleLike(
    RoutesToggleLike event,
    Emitter<RoutesFeedState> emit,
  ) async {
    if (_likeInFlightRouteIds.contains(event.routeId)) return;

    final index = state.routes.indexWhere((r) => r.id == event.routeId);
    if (index < 0) return;

    _likeInFlightRouteIds.add(event.routeId);
    try {
      final originalRoute = state.routes[index];
      final liked = !originalRoute.likedByMe;
      final nextCount = liked
          ? originalRoute.likeCount + 1
          : (originalRoute.likeCount > 0 ? originalRoute.likeCount - 1 : 0);

      emit(
        state.copyWith(
          routes: _withRoute(
            index,
            originalRoute.copyWith(likedByMe: liked, likeCount: nextCount),
          ),
        ),
      );

      final result = await _repository.setLike(event.routeId, liked);
      result.fold(
        (_) {
          final i = state.routes.indexWhere((r) => r.id == event.routeId);
          if (i < 0) return;
          emit(
            state.copyWith(
              routes: _withRoute(
                i,
                state.routes[i].copyWith(
                  likedByMe: originalRoute.likedByMe,
                  likeCount: originalRoute.likeCount,
                ),
              ),
            ),
          );
        },
        (_) {},
      );
    } finally {
      _likeInFlightRouteIds.remove(event.routeId);
    }
  }

  void _onLocalRouteUpdated(
    RoutesLocalRouteUpdated event,
    Emitter<RoutesFeedState> emit,
  ) {
    if (event.removed) {
      emit(
        state.copyWith(
          routes: state.routes.where((r) => r.id != event.routeId).toList(),
        ),
      );
      return;
    }
    final index = state.routes.indexWhere((r) => r.id == event.routeId);
    if (index < 0) return;
    final route = state.routes[index];
    emit(state.copyWith(routes: _withRoute(index, route.copyWith(
      likedByMe: event.likedByMe,
      likeCount: event.likeCount,
    ))));
  }

  List<SharedRouteEntity> _withRoute(int index, SharedRouteEntity route) {
    final list = List<SharedRouteEntity>.from(state.routes);
    list[index] = route;
    return list;
  }
}
