import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/gpx/data/gpx_writer.dart';
import 'package:helmove/features/gpx/presentation/gpx_export_action.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/ride_history/domain/repositories/ride_repository.dart';
import 'package:helmove/features/routes/presentation/widgets/share_route_sheet.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/presentation/share_card_page.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

class RideDetailPage extends StatefulWidget {
  final RideEntity ride;
  const RideDetailPage({super.key, required this.ride});

  @override
  State<RideDetailPage> createState() => _RideDetailPageState();
}

class _RideDetailPageState extends State<RideDetailPage> {
  late RideEntity _ride;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ride = widget.ride;
    final id = widget.ride.id;
    if (id != null) {
      unawaited(_fetchDetail(id));
    }
  }

  /// Sürüşü GPX `<trk>` olarak dışa aktarır (Plus). Detay zaten yüklendiği
  /// için noktalar elde — ek ağ çağrısı yok.
  Future<void> _exportGpx() async {
    await exportGpx(
      context,
      fileBaseName: _ride.title,
      buildXml: () async => GpxWriter.fromRide(_ride),
    );
  }

  Future<void> _fetchDetail(int id) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final full = await sl<RideRepository>().getRideById(id);
      if (!mounted) return;
      setState(() {
        _ride = full;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  /// Instagram'da paylaşılabilir görsel kart. İz için ham noktalar kullanılır;
  /// detay yanıtı gelene kadar buton pasif.
  void _openShareCard() {
    ShareCardPage.open(
      context,
      load: () async => ShareCardData.fromRide(_ride),
      fileBaseName: _ride.title,
    );
  }

  /// Sürüşü Rotalar feed'inde rota olarak paylaş.
  Future<void> _shareAsRoute() async {
    final l10n = AppLocalizations.of(context)!;
    final route = await ShareRouteSheet.show(context, ride: _ride);
    if (!mounted || route == null) return;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _MapSliver(
            ride: _ride,
            loading: _loading,
            onShare: _ride.id != null ? _shareAsRoute : null,
            // Noktalar detay yanıtıyla gelir; yüklenene kadar GPX/kart üretilemez.
            onExportGpx: _ride.points.length >= 2 ? _exportGpx : null,
            onShareCard: _ride.points.length >= 2 ? _openShareCard : null,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TitleRow(ride: _ride),
                  const SizedBox(height: 24),
                  _StatsGrid(ride: _ride),
                  const SizedBox(height: 24),
                  _PointsInfo(ride: _ride),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _ErrorBanner(
                      message: _error!,
                      onRetry: () =>
                          widget.ride.id != null ? _fetchDetail(widget.ride.id!) : null,
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapSliver extends StatelessWidget {
  final RideEntity ride;
  final bool loading;
  final VoidCallback? onShare;
  final VoidCallback? onExportGpx;
  final VoidCallback? onShareCard;
  const _MapSliver({
    required this.ride,
    required this.loading,
    this.onShare,
    this.onExportGpx,
    this.onShareCard,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPoints = ride.points.length >= 2;
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: AppFrostedButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => context.pop(),
        ),
      ),
      actions: [
        // Instagram/dış paylaşım için görsel kart.
        if (onShareCard != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: AppFrostedButton(
              icon: Icons.image_outlined,
              onTap: onShareCard!,
            ),
          ),
        // GPX dosyası olarak dışa aktar — aşağıdaki "paylaş" feed'e rota
        // paylaşımıdır, üçü farklı işlerdir.
        if (onExportGpx != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: AppFrostedButton(
              icon: Icons.download_outlined,
              onTap: onExportGpx!,
            ),
          ),
        if (onShare != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: AppFrostedButton(
              icon: Icons.ios_share_rounded,
              onTap: onShare!,
            ),
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: hasPoints
            ? _RouteMapView(points: ride.points)
            : (loading ? _MapLoading() : _MapPlaceholder()),
      ),
    );
  }
}

class _MapLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerLow,
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.map_outlined,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context)!.noMapData,
            style: AppTextStyles.bodySmall.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteMapView extends StatefulWidget {
  final List<RidePoint> points;
  const _RouteMapView({required this.points});

  @override
  State<_RouteMapView> createState() => _RouteMapViewState();
}

class _RouteMapViewState extends State<_RouteMapView> {
  static const String _dayStyleUri =
      'mapbox://styles/mapbox/navigation-day-v1';
  static const String _nightStyleUri =
      'mapbox://styles/mapbox/navigation-night-v1';

  String _styleFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? _nightStyleUri
          : _dayStyleUri;

  MapboxMap? _map;
  PolylineAnnotationManager? _lineManager;
  CircleAnnotationManager? _markerManager;

  CameraOptions get _initialCamera {
    final bounds = _boundsFor(widget.points);
    final centerLng = (bounds.minLng + bounds.maxLng) / 2;
    final centerLat = (bounds.minLat + bounds.maxLat) / 2;
    return CameraOptions(
      center: Point(coordinates: Position(centerLng, centerLat)),
      zoom: 12,
    );
  }

  _LatLngBounds _boundsFor(List<RidePoint> pts) {
    var minLat = pts.first.latitude, maxLat = pts.first.latitude;
    var minLng = pts.first.longitude, maxLng = pts.first.longitude;
    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    return _LatLngBounds(minLat, minLng, maxLat, maxLng);
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    _map = mapboxMap;
    await mapboxMap.scaleBar
        .updateSettings(ScaleBarSettings(enabled: false));
    await mapboxMap.compass.updateSettings(CompassSettings(enabled: false));
    await mapboxMap.attribution
        .updateSettings(AttributionSettings(enabled: false));
    await mapboxMap.logo.updateSettings(LogoSettings(enabled: false));

    _lineManager =
        await mapboxMap.annotations.createPolylineAnnotationManager();
    await _lineManager?.setLineCap(LineCap.ROUND);
    await _lineManager?.setLineJoin(LineJoin.ROUND);
    _markerManager =
        await mapboxMap.annotations.createCircleAnnotationManager();

    await _drawTrail();
    await _fitCamera();
  }

  Future<void> _drawTrail() async {
    final lineManager = _lineManager;
    final markerManager = _markerManager;
    if (lineManager == null || markerManager == null) return;

    final coords = widget.points
        .map((p) => Position(p.longitude, p.latitude))
        .toList(growable: false);
    final geometry = LineString(coordinates: coords);

    await lineManager.create(
      PolylineAnnotationOptions(
        geometry: geometry,
        lineColor: 0xFF6dd5ed,
        lineWidth: 5.0,
        lineOpacity: 0.95,
      ),
    );

    final first = widget.points.first;
    final last = widget.points.last;
    await markerManager.create(
      CircleAnnotationOptions(
        geometry:
            Point(coordinates: Position(first.longitude, first.latitude)),
        circleColor: 0xFF43e97b,
        circleRadius: 8,
        circleStrokeColor: 0xFFFFFFFF,
        circleStrokeWidth: 2,
      ),
    );
    await markerManager.create(
      CircleAnnotationOptions(
        geometry:
            Point(coordinates: Position(last.longitude, last.latitude)),
        circleColor: 0xFFf12711,
        circleRadius: 8,
        circleStrokeColor: 0xFFFFFFFF,
        circleStrokeWidth: 2,
      ),
    );
  }

  Future<void> _fitCamera() async {
    final map = _map;
    if (map == null) return;
    final coords =
        widget.points.map((p) => Point(coordinates: Position(p.longitude, p.latitude))).toList();
    final camera = await map.cameraForCoordinatesPadding(
      coords,
      CameraOptions(bearing: 0, pitch: 0),
      MbxEdgeInsets(top: 40, left: 40, bottom: 40, right: 40),
      null,
      null,
    );
    if (!mounted) return;
    await map.setCamera(camera);
  }

  @override
  Widget build(BuildContext context) {
    return MapWidget(
      key: const ValueKey('rideDetailMap'),
      styleUri: _styleFor(context),
      cameraOptions: _initialCamera,
      onMapCreated: _onMapCreated,
    );
  }
}

class _LatLngBounds {
  final double minLat, minLng, maxLat, maxLng;
  const _LatLngBounds(this.minLat, this.minLng, this.maxLat, this.maxLng);
}

class _TitleRow extends StatelessWidget {
  final RideEntity ride;
  const _TitleRow({required this.ride});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLabel = DateFormat(
      'd MMMM yyyy, HH:mm',
      Localizations.localeOf(context).languageCode,
    ).format(ride.startedAt.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ride.routeLabel.isNotEmpty ? ride.routeLabel : ride.title,
          style: AppTextStyles.h2.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          dateLabel,
          style: AppTextStyles.bodySmall.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final RideEntity ride;
  const _StatsGrid({required this.ride});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.7,
      children: [
        _StatCard(
          icon: Icons.straighten_rounded,
          label: l10n.distance,
          value: ride.distanceFormatted,
          color: const Color(0xFF2193b0),
        ),
        _StatCard(
          icon: Icons.timer_outlined,
          label: l10n.statDuration,
          value: ride.durationFormatted,
          color: const Color(0xFF6dd5ed),
        ),
        if (ride.avgSpeedKmh != null)
          _StatCard(
            icon: Icons.speed_rounded,
            label: l10n.statAvgSpeed,
            value:
                '${ride.avgSpeedKmh!.toStringAsFixed(0)} ${l10n.speedUnitKmh}',
            color: const Color(0xFF43e97b),
          ),
        if (ride.maxSpeedKmh != null)
          _StatCard(
            icon: Icons.bolt_rounded,
            label: l10n.statMaxSpeed,
            value:
                '${ride.maxSpeedKmh!.toStringAsFixed(0)} ${l10n.speedUnitKmh}',
            color: const Color(0xFFf12711),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTextStyles.h3.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PointsInfo extends StatelessWidget {
  final RideEntity ride;
  const _PointsInfo({required this.ride});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (ride.points.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            Icons.location_on_outlined,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Text(
            AppLocalizations.of(context)!.gpsPointsRecorded(ride.points.length),
            style: AppTextStyles.bodyMedium.copyWith
              (color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const _ErrorBanner({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.error, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.detailLoadFailed(message),
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context)!.retry),
            ),
        ],
      ),
    );
  }
}
