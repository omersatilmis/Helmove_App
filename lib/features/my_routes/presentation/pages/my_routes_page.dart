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
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/presentation/share_card_page.dart';
import 'package:helmove/l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context)!;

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
                    l10n.myRoutesTitle,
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
              tabs: [
                Tab(text: l10n.myRoutesTabHistory),
                Tab(text: l10n.myRoutesTabPlanned),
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
          final l10n = AppLocalizations.of(context)!;
          return _EmptyState(
            icon: Icons.route_rounded,
            title: l10n.rideHistoryEmptyTitle,
            subtitle: l10n.rideHistoryEmptySubtitle,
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
    final l10n = AppLocalizations.of(context)!;
    final route = await ShareRouteSheet.show(context, ride: ride);
    if (route == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.routeSharedSuccess),
        action: SnackBarAction(
          label: l10n.viewAction,
          onPressed: () => context.push('/routes/${route.id}', extra: route),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final provider = context.read<RideHistoryProvider>();
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteRideTitle),
        content: Text(l10n.deleteRideMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.giveUp),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.delete),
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
    final l10n = AppLocalizations.of(context)!;
    final dateLabel = DateFormat(
      'd MMM yyyy',
      Localizations.localeOf(context).languageCode,
    ).format(ride.startedAt);
    final isShared = ride.sharedRouteId != null;

    return MyRouteCard(
      imageUrl: ride.routeImageUrl,
      title: ride.routeLabel.isNotEmpty ? ride.routeLabel : ride.title,
      infoLine:
          '$dateLabel · ${ride.distanceFormatted} · ${ride.durationFormatted}',
      badge: isShared ? l10n.sharedBadge : null,
      onTap: () => context.push('/ride-history/${ride.id}', extra: ride),
      actionButton: isShared
          ? FilledButton.tonalIcon(
              onPressed: () => context.push('/routes/${ride.sharedRouteId}'),
              icon: const Icon(Icons.visibility_rounded, size: 16),
              label: Text(l10n.viewRouteAction),
              style: _actionStyle,
            )
          : FilledButton.tonalIcon(
              onPressed: ride.id != null ? () => _share(context) : null,
              icon: const Icon(Icons.ios_share_rounded, size: 16),
              label: Text(l10n.share),
              style: _actionStyle,
            ),
      menuItems: [
        if (ride.id != null)
          MyRouteCardMenuItem(
            icon: Icons.image_outlined,
            label: l10n.shareCardShareAction,
            onTap: () => _openShareCard(context),
          ),
        if (ride.id != null)
          MyRouteCardMenuItem(
            icon: Icons.ios_share_rounded,
            label: l10n.exportAsGpx,
            onTap: () => _exportGpx(context),
          ),
        if (ride.id != null)
          MyRouteCardMenuItem(
            icon: Icons.delete_outline_rounded,
            label: l10n.deleteRideAction,
            destructive: true,
            onTap: () => _delete(context),
          ),
      ],
    );
  }

  /// Paylaşılabilir görsel kart. Liste ucu nokta listesi döndürmüyor →
  /// iz için detay tembel olarak çekilir (kart sayfası spinner gösterir).
  void _openShareCard(BuildContext context) {
    final rideId = ride.id;
    if (rideId == null) return;
    final repository = sl<RideRepository>();

    ShareCardPage.open(
      context,
      load: () async =>
          ShareCardData.fromRide(await repository.getRideById(rideId)),
      fileBaseName: ride.title,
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
          final l10n = AppLocalizations.of(context)!;
          return _EmptyState(
            icon: Icons.map_outlined,
            title: l10n.plannedRoutesEmptyTitle,
            subtitle: l10n.plannedRoutesEmptySubtitle,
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
      // Harita sekmesindeki "geçici rota" şeridinde görünür; kullanıcı sekmeden
      // çıkınca rota otomatik temizlenir (bkz. MapPage._onRouterLocationChanged).
      label: route.displayTitle,
    );
    mapRoutePreloadNotifier.value = args;
    context.go('/map');
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteRouteTitle),
        content: Text(l10n.deleteRouteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.giveUp),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.delete),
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
    final l10n = AppLocalizations.of(context)!;
    final dateLabel = DateFormat(
      'd MMM yyyy',
      Localizations.localeOf(context).languageCode,
    ).format(route.savedAt.toLocal());

    return MyRouteCard(
      imageUrl: route.routeImageUrl,
      title: route.displayTitle,
      infoLine:
          '${l10n.savedOnPrefix}: $dateLabel · ${route.distanceFormatted} · ${route.durationFormatted}',
      onTap: () => _openOnMap(context),
      actionButton: FilledButton.tonalIcon(
        onPressed: () => _openOnMap(context),
        icon: const Icon(Icons.map_rounded, size: 16),
        label: Text(l10n.openOnMap),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle:
              AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      menuItems: [
        MyRouteCardMenuItem(
          icon: Icons.image_outlined,
          label: l10n.shareCardShareAction,
          onTap: () => ShareCardPage.open(
            context,
            // Planlanan rotanın geometrisi zaten elde — ağ çağrısı yok.
            load: () async => ShareCardData.fromSavedRoute(route),
            fileBaseName: route.displayTitle,
          ),
        ),
        MyRouteCardMenuItem(
          icon: Icons.ios_share_rounded,
          label: l10n.exportAsGpx,
          onTap: () => exportGpx(
            context,
            fileBaseName: route.displayTitle,
            // Planlanan rotanın geometrisi zaten elde — ağ çağrısı gerekmez.
            buildXml: () async => GpxWriter.fromSavedRoute(route),
          ),
        ),
        MyRouteCardMenuItem(
          icon: Icons.delete_outline_rounded,
          label: l10n.deleteRouteAction,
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
          FilledButton(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context)!.tryAgainButton),
          ),
        ],
      ),
    );
  }
}
