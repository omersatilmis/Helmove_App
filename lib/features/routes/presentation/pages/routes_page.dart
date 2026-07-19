import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import 'package:helmove/core/utils/free_ride_notifier.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/features/gpx/data/gpx_file_service.dart';
import 'package:helmove/features/gpx/domain/gpx_exception.dart';
import 'package:helmove/features/gpx/presentation/gpx_gate.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/domain/repositories/routes_repository.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_bloc.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_event.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_state.dart';
import 'package:helmove/features/routes/presentation/widgets/shared_route_card.dart';

/// [Rotalar] Paylaşılan rotalar feed'i — bottom bar 2. sekme.
/// DiscoverRidesPage iskeleti: arama → mod toggle → mesafe filtresi → liste.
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
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Konum servisleri kapalı.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Konum izni gerekli.');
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

    try {
      final document = await service.pickAndParse();
      if (document == null || !mounted) return; // kullanıcı iptal etti
      await context.push('/routes/gpx-preview', extra: document);
    } on GpxException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(content: Text('GPX dosyası okunamadı.')),
      );
    }
  }

  /// "Sürüşe Başla": haritaya geç + serbest sürüş kaydını tetikle.
  void _startFreeRide() {
    freeRideRequestNotifier.value = true;
    context.go('/map');
  }

  void _shareExternally(SharedRouteEntity route) {
    final label = route.routeLabel;
    SharePlus.instance.share(
      ShareParams(
        text:
            '${route.title}${label.isNotEmpty ? ' ($label)' : ''} — '
            '${route.distanceFormatted}, ${route.durationFormatted}. '
            'helmove\'da keşfet!',
      ),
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
          title: const Text('Rotalar'),
          actions: [
            IconButton(
              icon: const Icon(Icons.file_open_outlined),
              tooltip: 'GPX içe aktar',
              onPressed: _importGpx,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'routes_free_ride_fab',
          onPressed: _startFreeRide,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Sürüşe Başla'),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _buildSearchBar(colorScheme),
              _buildModeToggle(colorScheme),
              _buildFilterBar(colorScheme),
              const SizedBox(height: 4),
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
          hintText: 'Rota ara (isim, şehir)...',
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
                  label: 'Keşfet',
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
                  label: 'Yakındakiler',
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

  Widget _buildFilterBar(ColorScheme colorScheme) {
    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      buildWhen: (p, c) =>
          p.distanceFilter != c.distanceFilter || p.sort != c.sort,
      builder: (context, state) {
        final isPopular = state.sort == RoutesSort.popular;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              ChoiceChip(
                avatar: isPopular
                    ? null
                    : Icon(Icons.schedule_rounded,
                        size: 16, color: colorScheme.primary),
                label: const Text('Yeni'),
                selected: !isPopular,
                onSelected: (_) => context.read<RoutesFeedBloc>().add(
                  const RoutesSortChanged(popular: false),
                ),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                avatar: isPopular
                    ? Icon(Icons.local_fire_department_rounded,
                        size: 16, color: colorScheme.primary)
                    : null,
                label: const Text('Popüler'),
                selected: isPopular,
                onSelected: (_) => context.read<RoutesFeedBloc>().add(
                  const RoutesSortChanged(popular: true),
                ),
              ),
              Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: colorScheme.outlineVariant,
              ),
              ...RouteDistanceFilter.values.map((filter) {
                final selected = state.distanceFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter.label),
                    selected: selected,
                    onSelected: (_) => context.read<RoutesFeedBloc>().add(
                      RoutesDistanceFilterChanged(filter),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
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
            message: state.error ?? 'Bir hata oluştu.',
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
              'Henüz paylaşılan rota yok',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '"Sürüşe Başla" ile bir rota kaydet ve ilk paylaşan sen ol!',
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
              label: const Text('Tekrar dene'),
            ),
          ],
        ),
      ),
    );
  }
}
