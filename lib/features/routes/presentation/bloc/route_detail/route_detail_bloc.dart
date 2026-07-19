import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/shared_route_entity.dart';
import '../../../domain/repositories/routes_repository.dart';

// ── Events ────────────────────────────────────────────────────────────────────

sealed class RouteDetailEvent extends Equatable {
  const RouteDetailEvent();

  @override
  List<Object?> get props => [];
}

class RouteDetailRequested extends RouteDetailEvent {
  final int routeId;
  const RouteDetailRequested(this.routeId);

  @override
  List<Object?> get props => [routeId];
}

class RouteDetailLikeToggled extends RouteDetailEvent {
  const RouteDetailLikeToggled();
}

class RouteDetailDeleteRequested extends RouteDetailEvent {
  const RouteDetailDeleteRequested();
}

/// Düzenleme sheet'inden dönen güncel rota (PATCH yanıtı) state'e yazılır.
class RouteDetailRouteUpdated extends RouteDetailEvent {
  final SharedRouteEntity route;
  const RouteDetailRouteUpdated(this.route);

  @override
  List<Object?> get props => [route];
}

/// Yorum sheet'i kapanıp sayı değişince (ekleme/silme) state'e yansıtılır.
class RouteDetailCommentCountChanged extends RouteDetailEvent {
  final int count;
  const RouteDetailCommentCountChanged(this.count);

  @override
  List<Object?> get props => [count];
}

// ── State ─────────────────────────────────────────────────────────────────────

enum RouteDetailStatus { initial, loading, success, failure, deleted }

class RouteDetailState extends Equatable {
  final RouteDetailStatus status;
  final SharedRouteEntity? route;
  final String? error;
  final bool isDeleting;

  const RouteDetailState({
    this.status = RouteDetailStatus.initial,
    this.route,
    this.error,
    this.isDeleting = false,
  });

  RouteDetailState copyWith({
    RouteDetailStatus? status,
    SharedRouteEntity? route,
    String? error,
    bool? isDeleting,
  }) {
    return RouteDetailState(
      status: status ?? this.status,
      route: route ?? this.route,
      error: error,
      isDeleting: isDeleting ?? this.isDeleting,
    );
  }

  @override
  List<Object?> get props => [status, route, error, isDeleting];
}

// ── Bloc ──────────────────────────────────────────────────────────────────────

class RouteDetailBloc extends Bloc<RouteDetailEvent, RouteDetailState> {
  final RoutesRepository _repository;

  RouteDetailBloc(this._repository) : super(const RouteDetailState()) {
    on<RouteDetailRequested>(_onRequested);
    on<RouteDetailLikeToggled>(_onLikeToggled);
    on<RouteDetailDeleteRequested>(_onDeleteRequested);
    on<RouteDetailRouteUpdated>(
      (event, emit) => emit(
        state.copyWith(status: RouteDetailStatus.success, route: event.route),
      ),
    );
    on<RouteDetailCommentCountChanged>((event, emit) {
      final route = state.route;
      if (route == null || route.commentCount == event.count) return;
      emit(state.copyWith(route: route.copyWith(commentCount: event.count)));
    });
  }

  Future<void> _onRequested(
    RouteDetailRequested event,
    Emitter<RouteDetailState> emit,
  ) async {
    emit(state.copyWith(status: RouteDetailStatus.loading));
    final result = await _repository.getRouteDetail(event.routeId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: RouteDetailStatus.failure,
          error: failure.message,
        ),
      ),
      (route) => emit(
        state.copyWith(status: RouteDetailStatus.success, route: route),
      ),
    );
  }

  /// Optimistic beğeni; başarısızsa geri alınır.
  Future<void> _onLikeToggled(
    RouteDetailLikeToggled event,
    Emitter<RouteDetailState> emit,
  ) async {
    final route = state.route;
    if (route == null) return;
    final liked = !route.likedByMe;

    emit(state.copyWith(
      route: route.copyWith(
        likedByMe: liked,
        likeCount: route.likeCount + (liked ? 1 : -1),
      ),
    ));

    final result = await _repository.setLike(route.id, liked);
    result.fold(
      (_) {
        final current = state.route;
        if (current == null) return;
        emit(state.copyWith(
          route: current.copyWith(
            likedByMe: !liked,
            likeCount: current.likeCount + (liked ? -1 : 1),
          ),
        ));
      },
      (_) {},
    );
  }

  Future<void> _onDeleteRequested(
    RouteDetailDeleteRequested event,
    Emitter<RouteDetailState> emit,
  ) async {
    final route = state.route;
    if (route == null || state.isDeleting) return;

    emit(state.copyWith(isDeleting: true));
    final result = await _repository.deleteRoute(route.id);
    result.fold(
      (failure) => emit(
        state.copyWith(isDeleting: false, error: failure.message),
      ),
      (_) => emit(
        state.copyWith(status: RouteDetailStatus.deleted, isDeleting: false),
      ),
    );
  }
}
