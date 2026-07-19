import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:provider/provider.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/gpx/data/gpx_writer.dart';
import 'package:helmove/features/gpx/presentation/gpx_export_action.dart';
import 'package:helmove/features/ride_history/domain/repositories/ride_repository.dart';
import 'package:helmove/core/utils/map_route_preload_notifier.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/features/map/presentation/models/route_planner_args.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/my_routes/presentation/providers/saved_route_provider.dart';
import 'package:helmove/features/my_routes/presentation/widgets/my_route_card.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/ride_history/presentation/providers/ride_history_provider.dart';
import 'package:helmove/features/routes/presentation/widgets/share_route_sheet.dart';

class MyRoutesPage extends StatefulWidget {
  const MyRoutesPage({super.key});

  @override
  State<MyRoutesPage> createState() => _MyRoutesPageState();
}

class _MyRoutesPageState extends State<MyRoutesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RideHistoryProvider>().loadRides(refresh: true);
      context.read<SavedRouteProvider>().load();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  AppFrostedButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Rotalarım',
                    style: AppTextStyles.h3.copyWith(color: cs.onSurface),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TabBar(
              controller: _tab,
              labelStyle: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: AppTextStyles.bodyMedium,
              indicatorSize: TabBarIndicatorSize.label,
              tabs: const [
                Tab(text: 'Geçmiş Rotalarım'),
                Tab(text: 'Planlanan Rotalar'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _RideHistoryTab(),
                  _PlannedRoutesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Geçmiş Rotalarım sekmesi ──────────────────────────────────────────────────

class _RideHistoryTab extends StatefulWidget {
  @override
  State<_RideHistoryTab> createState() => _RideHistoryTabState();
}

class _RideHistoryTabState extends State<_RideHistoryTab> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      context.read<RideHistoryProvider>().loadRides();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RideHistoryProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && provider.rides.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null && provider.rides.isEmpty) {
          return _ErrorState(
            message: provider.error!,
            onRetry: () => provider.loadRides(refresh: true),
          );
        }
        if (provider.isEmpty) {
          return _EmptyState(
            icon: Icons.route_rounded,
            title: 'Henüz sürüş geçmişin yok',
            subtitle: 'Sürüşe çıktığında burada görünecek.',
          );
        }
        return RefreshIndicator(
          onRefresh: () => provider.loadRides(refresh: true),
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: provider.rides.length + (provider.hasMore ? 1 : 0),
            itemBuilder: (context, i) {
              if (i == provider.rides.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return _RideTile(ride: provider.rides[i]);
            },
          ),
        );
      },
    );
  }
}

class _RideTile extends StatelessWidget {
  final RideEntity ride;
  const _RideTile({required this.ride});

  /// Sürüşü rota olarak paylaş (Rotalar feed'ine).
  Future<void> _share(BuildContext context) async {
    final route = await ShareRouteSheet.show(context, ride: ride);
    if (route == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Rotan paylaşıldı!'),
        action: SnackBarAction(
          label: 'Gör',
          onPressed: () => context.push('/routes/${route.id}', extra: route),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final provider = context.read<RideHistoryProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sürüşü Sil'),
        content: const Text(
          'Bu sürüş kaydı kalıcı olarak silinecek. Emin misin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true && ride.id != null) {
      await provider.deleteRide(ride.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('d MMM yyyy', 'tr_TR').format(ride.startedAt);
    final isShared = ride.sharedRouteId != null;

    return MyRouteCard(
      imageUrl: ride.routeImageUrl,
      title: ride.routeLabel.isNotEmpty ? ride.routeLabel : ride.title,
      infoLine:
          '$dateLabel · ${ride.distanceFormatted} · ${ride.durationFormatted}',
      badge: isShared ? 'Paylaşıldı' : null,
      onTap: () => context.push('/ride-history/${ride.id}', extra: ride),
      actionButton: isShared
          ? FilledButton.tonalIcon(
              onPressed: () => context.push('/routes/${ride.sharedRouteId}'),
              icon: const Icon(Icons.visibility_rounded, size: 16),
              label: const Text('Rotayı Gör'),
              style: _actionStyle,
            )
          : FilledButton.tonalIcon(
              onPressed: ride.id != null ? () => _share(context) : null,
              icon: const Icon(Icons.ios_share_rounded, size: 16),
              label: const Text('Paylaş'),
              style: _actionStyle,
            ),
      menuItems: [
        if (ride.id != null)
          MyRouteCardMenuItem(
            icon: Icons.ios_share_rounded,
            label: 'GPX olarak dışa aktar',
            onTap: () => _exportGpx(context),
          ),
        if (ride.id != null)
          MyRouteCardMenuItem(
            icon: Icons.delete_outline_rounded,
            label: 'Sürüşü Sil',
            destructive: true,
            onTap: () => _delete(context),
          ),
      ],
    );
  }

  /// Sürüşü GPX `<trk>` olarak dışa aktarır (Plus).
  ///
  /// Liste ucu (`/api/rides/me`) nokta listesini döndürmediği için önce detay
  /// çağrılır — bu yüzden akış tembel: `exportGpx` yükleniyor gösterir.
  Future<void> _exportGpx(BuildContext context) async {
    final rideId = ride.id;
    if (rideId == null) return;
    final repository = sl<RideRepository>();

    await exportGpx(
      context,
      fileBaseName: ride.title,
      buildXml: () async {
        final full = await repository.getRideById(rideId);
        return GpxWriter.fromRide(full);
      },
    );
  }

  static final ButtonStyle _actionStyle = FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    textStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
  );
}

// ── Planlanan Rotalar sekmesi ─────────────────────────────────────────────────

class _PlannedRoutesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<SavedRouteProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null) {
          return _ErrorState(
            message: provider.error!,
            onRetry: provider.load,
          );
        }
        if (provider.isEmpty) {
          return _EmptyState(
            icon: Icons.map_outlined,
            title: 'Kayıtlı rota yok',
            subtitle:
                'Rota keşfederken "Bu rotayı kullan" dersen\nburada saklanır.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: provider.routes.length,
          itemBuilder: (context, i) =>
              _SavedRouteTile(route: provider.routes[i]),
        );
      },
    );
  }
}

class _SavedRouteTile extends StatelessWidget {
  final SavedRouteEntity route;
  const _SavedRouteTile({required this.route});

  /// Rotayı normal harita sekmesinde start/end önceden dolu şekilde açar —
  /// planlama moduna GİRMEZ, böylece gerçek "Başlat" (navigasyon) butonu
  /// görünür kalır. Köprü: [mapRoutePreloadNotifier] (freeRideRequestNotifier
  /// ile aynı desen).
  void _openOnMap(BuildContext context) {
    final args = RoutePlannerArgs(
      start: LocationEntity(
        point: Point(
          coordinates: Position(route.startLng, route.startLat),
        ),
        label: route.startLabel,
      ),
      end: LocationEntity(
        point: Point(
          coordinates: Position(route.endLng, route.endLat),
        ),
        label: route.endLabel,
      ),
      stops: route.stops
          .map(
            (s) => LocationEntity(
              point: Point(coordinates: Position(s.lng, s.lat)),
              label: s.label ?? '',
            ),
          )
          .toList(),
    );
    mapRoutePreloadNotifier.value = args;
    context.go('/map');
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rotayı Sil'),
        content: const Text('Bu rota kayıtlardan silinecek. Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<SavedRouteProvider>().delete(route.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        DateFormat('d MMM yyyy', 'tr_TR').format(route.savedAt.toLocal());

    return MyRouteCard(
      imageUrl: route.routeImageUrl,
      title: route.displayTitle,
      infoLine:
          'Kaydedildi: $dateLabel · ${route.distanceFormatted} · ${route.durationFormatted}',
      onTap: () => _openOnMap(context),
      actionButton: FilledButton.tonalIcon(
        onPressed: () => _openOnMap(context),
        icon: const Icon(Icons.map_rounded, size: 16),
        label: const Text('Haritada Aç'),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle:
              AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      menuItems: [
        MyRouteCardMenuItem(
          icon: Icons.ios_share_rounded,
          label: 'GPX olarak dışa aktar',
          onTap: () => exportGpx(
            context,
            fileBaseName: route.displayTitle,
            // Planlanan rotanın geometrisi zaten elde — ağ çağrısı gerekmez.
            buildXml: () async => GpxWriter.fromSavedRoute(route),
          ),
        ),
        MyRouteCardMenuItem(
          icon: Icons.delete_outline_rounded,
          label: 'Rotayı Sil',
          destructive: true,
          onTap: () => _delete(context),
        ),
      ],
    );
  }
}

// ── Ortak yardımcı widget'lar ─────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppTextStyles.bodyMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Tekrar Dene')),
        ],
      ),
    );
  }
}
