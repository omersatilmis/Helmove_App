import 'package:equatable/equatable.dart';

import '../../../../content/posts/domain/entities/feed_scope.dart';

sealed class RoutesFeedEvent extends Equatable {
  const RoutesFeedEvent();

  @override
  List<Object?> get props => [];
}

/// Arama metni değişti (debounce'lu).
class RoutesQueryChanged extends RoutesFeedEvent {
  final String query;
  const RoutesQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

/// Kapsam çipi değişti (Global / Ülkem / Arkadaşlar / Rotalarım).
/// Aktif mod (Keşfet veya Yakındakiler) korunur, liste baştan yüklenir.
class RoutesScopeChanged extends RoutesFeedEvent {
  final FeedScope scope;
  const RoutesScopeChanged(this.scope);

  @override
  List<Object?> get props => [scope];
}

/// Mod değişti (Keşfet ↔ Yakındakiler).
class RoutesModeChanged extends RoutesFeedEvent {
  final bool nearby;
  const RoutesModeChanged({required this.nearby});

  @override
  List<Object?> get props => [nearby];
}

/// Yakındaki rotalar istendi (konum UI'da alınıp geçirilir).
class RoutesNearbyRequested extends RoutesFeedEvent {
  final double latitude;
  final double longitude;
  const RoutesNearbyRequested(this.latitude, this.longitude);

  @override
  List<Object?> get props => [latitude, longitude];
}

/// Mevcut mod/filtrelerle yeniden yükle (pull-to-refresh / retry / ilk açılış).
class RoutesRefreshed extends RoutesFeedEvent {
  const RoutesRefreshed();
}

/// Sonraki sayfa (sonsuz kaydırma).
class RoutesLoadMoreRequested extends RoutesFeedEvent {
  const RoutesLoadMoreRequested();
}

/// Karttaki beğeni butonu — optimistic toggle.
class RoutesToggleLike extends RoutesFeedEvent {
  final int routeId;
  const RoutesToggleLike(this.routeId);

  @override
  List<Object?> get props => [routeId];
}

/// Detay sayfasından dönen güncel rota (beğeni senkronu) veya yeni paylaşım
/// sonrası feed'e yerel ekleme/silme yansıtması.
class RoutesLocalRouteUpdated extends RoutesFeedEvent {
  final int routeId;
  final bool? likedByMe;
  final int? likeCount;
  final bool removed;
  const RoutesLocalRouteUpdated(
    this.routeId, {
    this.likedByMe,
    this.likeCount,
    this.removed = false,
  });

  @override
  List<Object?> get props => [routeId, likedByMe, likeCount, removed];
}
