import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/features/content/posts/domain/entities/feed_scope.dart';
import 'package:helmove/features/routes/domain/repositories/routes_repository.dart';
import 'package:helmove/features/routes/presentation/routes_scope_l10n.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/presentation/share_card_page.dart';
import 'package:helmove/features/gpx/data/gpx_file_service.dart';
import 'package:helmove/features/gpx/domain/gpx_exception.dart';
import 'package:helmove/features/gpx/presentation/gpx_gate.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_bloc.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_event.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_state.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/features/routes/presentation/widgets/shared_route_card.dart';
import 'package:helmove/core/error/failure_l10n.dart';

/// [Rotalar] Paylaşılan rotalar feed'i — bottom bar 2. sekme.
/// İskelet: arama → kapsam çipleri (Global/Ülkem/Arkadaşlar/Rotalarım) →
/// mod toggle (Keşfet / Yakındakiler) → liste.
///
/// Kapsam çipleri anasayfa feed'iyle aynı `?scope=` sözleşmesini kullanır ve
/// her iki modda da geçerlidir (Yakındakiler'de yarıçapın üstüne biner).
///
/// Mesafe aralığı chip'leri ve Yeni/Popüler sıralaması kaldırıldı: "Yakındakiler"
/// zaten mesafe temelli bir mod olduğundan yanında km filtreleri olması kafa
/// karıştırıyordu. Keşfet en yeniden sıralanır.
class RoutesPage extends StatefulWidget {
  const RoutesPage({super.key});

  @override
  State<RoutesPage> createState() => _RoutesPageState();
}

class _RoutesPageState extends State<RoutesPage> {
  final TextEditingController _searchController = TextEditingController();
  bool _resolvingLocation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RoutesFeedBloc>().add(const RoutesRefreshed());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _switchToNearby() async {
    if (_resolvingLocation) return;
    setState(() => _resolvingLocation = true);
    try {
      final position = await _currentPosition();
      if (!mounted) return;
      context.read<RoutesFeedBloc>().add(
        RoutesNearbyRequested(position.latitude, position.longitude),
      );
    } catch (e) {
      if (!mounted) return;
      context.read<RoutesFeedBloc>().add(
        const RoutesModeChanged(nearby: false),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  Future<Position> _currentPosition() async {
    final l10n = AppLocalizations.of(context)!;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(l10n.locationServicesDisabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(l10n.locationPermissionRequired);
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  /// GPX dosyasından rota içe aktarır (Plus).
  ///
  /// Dosya seçildikten sonra parse isolate'te yapılır (büyük izler main
  /// thread'i saniyelerce bloklar), sonuç önizleme ekranında gösterilir.
  Future<void> _importGpx() async {
    if (!await ensureGpxAccess(context)) return;
    if (!mounted) return;

    const service = GpxFileService();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;

    try {
      final document = await service.pickAndParse();
      if (document == null || !mounted) return; // kullanıcı iptal etti
      await context.push('/routes/gpx-preview', extra: document);
    } on GpxException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.gpxReadFailed)),
      );
    }
  }

  /// Paylaşılabilir görsel kartı açar.
  ///
  /// Feed entity'sinde `polyline` gelmiyor (yalnız detay ucunda dolu) — izi
  /// çizebilmek için detay isteği yapılır; başarısız olursa kart özet veriyle
  /// (izsiz) yine açılır.
  void _shareExternally(SharedRouteEntity route) {
    ShareCardPage.open(
      context,
      load: () async {
        final polyline = route.polyline;
        if (polyline != null && polyline.isNotEmpty) {
          return ShareCardData.fromSharedRoute(route);
        }
        final result = await sl<RoutesRepository>().getRouteDetail(route.id);
        return result.fold(
          (_) => ShareCardData.fromSharedRoute(route),
          (full) => ShareCardData.fromSharedRoute(full),
        );
      },
      fileBaseName: route.title,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // Kullanıcı arama (arkadaş ekle) butonu anasayfa app bar'ına taşındı
        // (mesajlar ikonunun yanı) — home_page.dart / _HomeTopAppBar.
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(AppLocalizations.of(context)!.bottomNavRoutes),
          actions: [
            IconButton(
              icon: const Icon(Icons.file_open_outlined),
              tooltip: AppLocalizations.of(context)!.gpxImport,
              onPressed: _importGpx,
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _buildSearchBar(colorScheme),
              _buildScopeChips(colorScheme),
              _buildModeToggle(colorScheme),
              const SizedBox(height: 8),
              Expanded(child: _buildResults(colorScheme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (q) =>
            context.read<RoutesFeedBloc>().add(RoutesQueryChanged(q)),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.routeSearchHint,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchController.clear();
                      context.read<RoutesFeedBloc>().add(
                        const RoutesQueryChanged(''),
                      );
                    },
                  ),
          ),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  /// Kapsam filtresi: Global / Ülkem / Arkadaşlar / Rotalarım — anasayfa
  /// feed'indeki çiplerle aynı sözleşme ve aynı görsel dil.
  Widget _buildScopeChips(ColorScheme colorScheme) {
    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      buildWhen: (p, c) => p.scope != c.scope,
      builder: (context, state) {
        return SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            itemCount: FeedScope.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final scope = FeedScope.values[index];
              final isSelected = scope == state.scope;
              return Material(
                color: isSelected
                    ? colorScheme.primary.withValues(alpha: 0.12)
                    : colorScheme.onSurface.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.read<RoutesFeedBloc>().add(
                    RoutesScopeChanged(scope),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? colorScheme.primary.withValues(alpha: 0.6)
                            : colorScheme.onSurface.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Text(
                      scope.routesLabel(AppLocalizations.of(context)!),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurface.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildModeToggle(ColorScheme colorScheme) {
    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      buildWhen: (p, c) => p.mode != c.mode,
      builder: (context, state) {
        final isNearby = state.mode == RoutesFeedMode.nearby;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _modeButton(
                  colorScheme,
                  label: AppLocalizations.of(context)!.discoverTab,
                  icon: Icons.explore_rounded,
                  selected: !isNearby,
                  onTap: () => context.read<RoutesFeedBloc>().add(
                    const RoutesModeChanged(nearby: false),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _modeButton(
                  colorScheme,
                  label: AppLocalizations.of(context)!.nearbyAction,
                  icon: _resolvingLocation
                      ? Icons.hourglass_top_rounded
                      : Icons.near_me_rounded,
                  selected: isNearby,
                  onTap: _resolvingLocation ? null : _switchToNearby,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _modeButton(
    ColorScheme colorScheme, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: selected
          ? colorScheme.primary.withValues(alpha: 0.15)
          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? colorScheme.primary.withValues(alpha: 0.4)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(ColorScheme colorScheme) {
    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      builder: (context, state) {
        final showInitialLoader =
            state.status == RoutesFeedStatus.loading && state.routes.isEmpty;
        if (showInitialLoader) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.status == RoutesFeedStatus.failure && state.routes.isEmpty) {
          return _ErrorView(
            message: errorTextOr(state.error, AppLocalizations.of(context)!.errorOccurred),
            onRetry: () =>
                context.read<RoutesFeedBloc>().add(const RoutesRefreshed()),
          );
        }

        if (state.routes.isEmpty) {
          return const _EmptyView();
        }

        final showFooter = state.hasMore || state.isLoadingMore;
        return RefreshIndicator(
          onRefresh: () async =>
              context.read<RoutesFeedBloc>().add(const RoutesRefreshed()),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (state.hasMore &&
                  !state.isLoadingMore &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 300) {
                context.read<RoutesFeedBloc>().add(
                  const RoutesLoadMoreRequested(),
                );
              }
              return false;
            },
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.routes.length + (showFooter ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= state.routes.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final route = state.routes[i];
                return SharedRouteCard(
                  route: route,
                  onTap: () => _openDetail(route),
                  onLike: () => context.read<RoutesFeedBloc>().add(
                    RoutesToggleLike(route.id),
                  ),
                  onComment: () => _openDetail(route),
                  onShare: () => _shareExternally(route),
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _openDetail(SharedRouteEntity route) {
    context.push('/routes/${route.id}', extra: route);
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.route_outlined,
              size: 56,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.noSharedRoutesYet,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(context)!.noSharedRoutesHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(AppLocalizations.of(context)!.retry),
            ),
          ],
        ),
      ),
    );
  }
}
