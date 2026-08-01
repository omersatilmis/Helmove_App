import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:provider/provider.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/map_route_preload_notifier.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/features/my_routes/presentation/providers/saved_route_provider.dart';

import '../../domain/entities/gpx_document.dart';
import '../../domain/gpx_import_policy.dart';
import '../../domain/gpx_route_mapper.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// İçe aktarılan GPX'in kaydedilmeden önce gösterildiği önizleme.
///
/// Kullanıcı dosyanın gerçekten istediği rota olduğunu görür, adını
/// düzeltir (GPX adları çoğu zaman `Track_2019-04-11 083122` gibi olur) ve
/// ya Rotalarım'a kaydeder ya da doğrudan haritada açar.
class GpxPreviewPage extends StatefulWidget {
  final GpxDocument document;

  const GpxPreviewPage({super.key, required this.document});

  @override
  State<GpxPreviewPage> createState() => _GpxPreviewPageState();
}

class _GpxPreviewPageState extends State<GpxPreviewPage> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.document.name ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? get _routeName {
    final text = _nameController.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _saveToMyRoutes() async {
    if (_saving) return;
    setState(() => _saving = true);

    final provider = context.read<SavedRouteProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    // await'ten önce yakalanır; sonrasında context'ten okunamaz.
    final l10n = AppLocalizations.of(context)!;
    final draft = GpxRouteMapper.toSavedRouteDraft(
      widget.document,
      l10n: l10n,
      overrideName: _routeName,
    );

    try {
      await provider.importFromGpx(draft);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.gpxSavedToMyRoutes),
          action: SnackBarAction(
            label: l10n.openAction,
            onPressed: () => router.push('/my-routes'),
          ),
        ),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  /// Kaydetmeden haritaya yükler. `corridor` sayesinde hesaplanan rota
  /// GPX'in güzergâhını takip eder ve navigasyon başlatılabilir.
  void _openOnMap() {
    mapRoutePreloadNotifier.value = GpxRouteMapper.toPlannerArgs(
      widget.document,
      l10n: AppLocalizations.of(context)!,
      overrideName: _routeName,
    );
    context.go('/map');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.gpxPreviewTitle),
        ),
        body: Column(
          children: [
            Expanded(
              flex: 5,
              child: _GpxMapPreview(document: widget.document),
            ),
            Expanded(
              flex: 6,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.viewInsetsOf(context).bottom + 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 120,
                      decoration: InputDecoration(
                        labelText: l10n.routeNameLabel,
                        hintText: l10n.gpxRouteNameHint,
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildSummary(theme),
                    ..._buildNotices(theme),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveToMyRoutes,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.bookmark_add_outlined),
                        label: Text(
                          _saving ? l10n.saving : l10n.saveToMyRoutes,
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _saving ? null : _openOnMap,
                        icon: const Icon(Icons.map_outlined),
                        label: Text(l10n.openOnMap),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final document = widget.document;
    final distanceKm = GpxRouteMapper.distanceMeters(document) / 1000;
    final pointCount = GpxRouteMapper.fittedPointCount(document);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(
          icon: Icons.straighten_rounded,
          label: distanceKm >= 10
              ? '${distanceKm.toStringAsFixed(0)} km'
              : '${distanceKm.toStringAsFixed(1)} km',
        ),
        _Chip(
          icon: Icons.timeline_rounded,
          label: l10n.pointsCount(pointCount),
        ),
        _Chip(
          icon: Icons.category_outlined,
          label: _kindLabel(document.kind, l10n),
        ),
        if (document.startedAt != null)
          _Chip(
            icon: Icons.event_outlined,
            label: _formatDate(context, document.startedAt!.toLocal()),
          ),
        if (document.waypoints.isNotEmpty &&
            document.kind != GpxSourceKind.waypointsOnly)
          _Chip(
            icon: Icons.place_outlined,
            label: l10n.stopsCount(document.waypoints.length),
          ),
      ],
    );
  }

  List<Widget> _buildNotices(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final document = widget.document;
    final fitted = GpxRouteMapper.fittedPointCount(document);
    final notices = <String>[
      if (fitted < document.rawPointCount)
        l10n.gpxSimplifiedNote(document.rawPointCount, fitted),
      if (document.segmentCount > 1)
        l10n.gpxMergedSegmentsNote(document.segmentCount),
      if (document.kind == GpxSourceKind.waypointsOnly) l10n.gpxNoTrackNote,
      if (document.waypoints.length > GpxImportPolicy.maxWaypoints)
        l10n.gpxWaypointLimitNote(
          GpxImportPolicy.maxWaypoints,
          document.waypoints.length,
        ),
    ];

    if (notices.isEmpty) return const [];

    return [
      const SizedBox(height: 12),
      for (final notice in notices)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  notice,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  static String _kindLabel(GpxSourceKind kind, AppLocalizations l10n) =>
      switch (kind) {
        GpxSourceKind.track => l10n.gpxSourceTrack,
        GpxSourceKind.route => l10n.gpxSourceRoute,
        GpxSourceKind.waypointsOnly => l10n.gpxSourceWaypoints,
      };

  /// Ay adları elle listelenmez — intl aktif dilin kısaltmalarını verir.
  static String _formatDate(BuildContext context, DateTime d) => DateFormat(
    'd MMM yyyy',
    Localizations.localeOf(context).languageCode,
  ).format(d);
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Chip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: colorScheme.onSurface.withValues(alpha: 0.05),
        border: Border.all(
          color: colorScheme.onSurface.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// GPX izinin harita önizlemesi — `ride_detail_page.dart:_RouteMapView`
/// deseniyle aynı (statik görsel değil canlı MapWidget: rota henüz
/// kaydedilmediği için backend'in ürettiği routeImageUrl yok).
class _GpxMapPreview extends StatefulWidget {
  final GpxDocument document;

  const _GpxMapPreview({required this.document});

  @override
  State<_GpxMapPreview> createState() => _GpxMapPreviewState();
}

class _GpxMapPreviewState extends State<_GpxMapPreview> {
  static const _dayStyleUri = 'mapbox://styles/mapbox/navigation-day-v1';
  static const _nightStyleUri = 'mapbox://styles/mapbox/navigation-night-v1';

  MapboxMap? _map;

  List<Position> get _coordinates => widget.document.points
      .map((p) => Position(p.lng, p.lat))
      .toList(growable: false);

  Future<void> _onMapCreated(MapboxMap map) async {
    _map = map;
    await map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    await map.compass.updateSettings(CompassSettings(enabled: false));
    await map.attribution.updateSettings(AttributionSettings(enabled: false));
    await map.logo.updateSettings(LogoSettings(enabled: false));

    final lineManager = await map.annotations.createPolylineAnnotationManager();
    await lineManager.setLineCap(LineCap.ROUND);
    await lineManager.setLineJoin(LineJoin.ROUND);
    final markerManager =
        await map.annotations.createCircleAnnotationManager();

    final coordinates = _coordinates;
    await lineManager.create(
      PolylineAnnotationOptions(
        geometry: LineString(coordinates: coordinates),
        lineColor: 0xFF6dd5ed,
        lineWidth: 5.0,
        lineOpacity: 0.95,
      ),
    );
    await markerManager.create(
      CircleAnnotationOptions(
        geometry: Point(coordinates: coordinates.first),
        circleColor: 0xFF43e97b,
        circleRadius: 8,
        circleStrokeColor: 0xFFFFFFFF,
        circleStrokeWidth: 2,
      ),
    );
    await markerManager.create(
      CircleAnnotationOptions(
        geometry: Point(coordinates: coordinates.last),
        circleColor: 0xFFf12711,
        circleRadius: 8,
        circleStrokeColor: 0xFFFFFFFF,
        circleStrokeWidth: 2,
      ),
    );

    await _fitCamera();
  }

  Future<void> _fitCamera() async {
    final map = _map;
    if (map == null) return;
    final camera = await map.cameraForCoordinatesPadding(
      _coordinates.map((c) => Point(coordinates: c)).toList(),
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
    final coordinates = _coordinates;
    final centerLng =
        coordinates.map((c) => c.lng.toDouble()).reduce((a, b) => a + b) /
            coordinates.length;
    final centerLat =
        coordinates.map((c) => c.lat.toDouble()).reduce((a, b) => a + b) /
            coordinates.length;

    return MapWidget(
      key: const ValueKey('gpxPreviewMap'),
      styleUri: Theme.of(context).brightness == Brightness.dark
          ? _nightStyleUri
          : _dayStyleUri,
      cameraOptions: CameraOptions(
        center: Point(coordinates: Position(centerLng, centerLat)),
        zoom: 11,
      ),
      onMapCreated: _onMapCreated,
    );
  }
}
