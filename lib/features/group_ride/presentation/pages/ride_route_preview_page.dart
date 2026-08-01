import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/theme_provider.dart';
import 'package:helmove/features/map/config/mapbox_config.dart';
import 'package:helmove/features/map/presentation/models/map_style_type.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Grup sürüşü rotasının salt-okunur tam ekran önizlemesi.
///
/// Neden ayrı sayfa: rota "Haritada Göster" ile harita sekmesinin routing
/// state'ine yazıldığında orada kalıcı hale geliyordu — 10 gün sonraki bir tur
/// için harita sekmesi sürekli o rotayı çiziyordu. Rota artık ait olduğu turun
/// ekranından açılan bu sayfada yaşar; sayfa kapanınca hiçbir iz bırakmaz
/// (kendi MapWidget'ı vardır, MapBloc'a dokunmaz).
///
/// Navigasyon başlatmak isteyen kullanıcı [onStartNavigation] ile harita
/// sekmesine geçer; rota oraya ancak o zaman ve geçici olarak taşınır.
class RideRoutePreviewArgs {
  final String title;
  final String startLabel;
  final String endLabel;

  /// Uç nokta koordinatları — AppLocalizations.of(context)!.startNavigationAction rotayı harita sekmesine
  /// bunlarla taşır (bkz. `mapRoutePreloadNotifier`).
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;

  /// Encoded polyline (backend `routeGeometry`). Boşsa yalnızca uç noktalar
  /// gösterilir.
  final String? geometry;
  final double? distanceMeters;
  final int? durationSeconds;

  const RideRoutePreviewArgs({
    required this.title,
    required this.startLabel,
    required this.endLabel,
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    this.geometry,
    this.distanceMeters,
    this.durationSeconds,
  });

  static RideRoutePreviewArgs? fromExtra(Object? extra) =>
      extra is RideRoutePreviewArgs ? extra : null;
}

class RideRoutePreviewPage extends StatefulWidget {
  final RideRoutePreviewArgs args;

  /// AppLocalizations.of(context)!.startNavigationAction — null ise buton gizlenir.
  final VoidCallback? onStartNavigation;

  const RideRoutePreviewPage({
    super.key,
    required this.args,
    this.onStartNavigation,
  });

  @override
  State<RideRoutePreviewPage> createState() => _RideRoutePreviewPageState();
}

class _RideRoutePreviewPageState extends State<RideRoutePreviewPage> {
  /// Kullanıcının harita sekmesinde seçtiği görünüm burada da geçerli —
  /// önizleme "başka bir harita" gibi görünmemeli. Yüklenene kadar sayfa
  /// haritayı çizmez (stil sonradan değişince MapWidget kendini yenilemez).
  MapStyleType? _styleType;

  MapboxMap? _map;
  PolylineAnnotationManager? _lineManager;
  CircleAnnotationManager? _pointManager;

  late final List<Point> _points = _decodePoints();

  List<Point> _decodePoints() {
    final geometry = widget.args.geometry;
    if (geometry == null || geometry.isEmpty) return const [];
    return PolylineCodec.decode(geometry);
  }

  @override
  void initState() {
    super.initState();
    MapboxOptions.setAccessToken(MapboxConfig.accessToken);
    unawaited(_loadStyleType());
  }

  Future<void> _loadStyleType() async {
    final type = await MapStyleType.loadSaved();
    if (mounted) setState(() => _styleType = type);
  }

  bool get _isDarkMode {
    final mode = sl<ThemeProvider>().themeMode;
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  /// Standard stilleri tek URI kullanır; koyu görünüm stil yüklendikten sonra
  /// lightPreset ile gelir (MapPage ile aynı davranış).
  Future<void> _onStyleLoaded(StyleLoadedEventData _) async {
    final map = _map;
    final styleType = _styleType;
    if (map == null || styleType == null) return;
    await styleType.applyLightPreset(map, isDark: _isDarkMode);
  }

  Future<void> _onMapCreated(MapboxMap map) async {
    _map = map;
    // Salt-okunur: kullanıcı kaydırıp yakınlaştırabilir ama harita üzerinde
    // düzenleme yok; süsleri de kapatıyoruz.
    await map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    await map.compass.updateSettings(CompassSettings(enabled: false));
    _lineManager = await map.annotations.createPolylineAnnotationManager();
    _pointManager = await map.annotations.createCircleAnnotationManager();
    await _lineManager?.setLineCap(LineCap.ROUND);
    await _lineManager?.setLineJoin(LineJoin.ROUND);
    await _drawRoute();
  }

  Future<void> _drawRoute() async {
    if (_points.length < 2) return;

    await _lineManager?.create(
      PolylineAnnotationOptions(
        geometry: LineString(
          coordinates: _points.map((p) => p.coordinates).toList(),
        ),
        lineColor: const Color(0xFF2E7DFF).toARGB32(),
        lineWidth: 6.0,
        lineOpacity: 0.95,
      ),
    );

    // Uç noktalar: başlangıç yeşil, bitiş kırmızı.
    await _pointManager?.create(
      CircleAnnotationOptions(
        geometry: _points.first,
        circleRadius: 8,
        circleColor: const Color(0xFF3DDC84).toARGB32(),
        circleStrokeWidth: 2,
        circleStrokeColor: Colors.white.toARGB32(),
      ),
    );
    await _pointManager?.create(
      CircleAnnotationOptions(
        geometry: _points.last,
        circleRadius: 8,
        circleColor: const Color(0xFFFF5252).toARGB32(),
        circleStrokeWidth: 2,
        circleStrokeColor: Colors.white.toARGB32(),
      ),
    );

    await _fitToRoute();
  }

  /// Rotanın tamamını ekrana sığdır — kullanıcı önce bütünü görsün.
  Future<void> _fitToRoute() async {
    final map = _map;
    if (map == null || _points.length < 2) return;

    var minLat = double.infinity, maxLat = -double.infinity;
    var minLng = double.infinity, maxLng = -double.infinity;
    for (final p in _points) {
      final lat = p.coordinates.lat.toDouble();
      final lng = p.coordinates.lng.toDouble();
      if (lat < minLat) minLat = lat;
      if (lat > maxLat) maxLat = lat;
      if (lng < minLng) minLng = lng;
      if (lng > maxLng) maxLng = lng;
    }

    final camera = await map.cameraForCoordinateBounds(
      CoordinateBounds(
        southwest: Point(coordinates: Position(minLng, minLat)),
        northeast: Point(coordinates: Position(maxLng, maxLat)),
        infiniteBounds: false,
      ),
      // Alt bilgi kartı rotanın üstünü kapatmasın.
      MbxEdgeInsets(top: 90, left: 48, bottom: 220, right: 48),
      null,
      null,
      null,
      null,
    );
    await map.flyTo(camera, MapAnimationOptions(duration: 600));
  }

  String get _distanceLabel {
    final meters = widget.args.distanceMeters;
    if (meters == null || meters <= 0) return '—';
    final km = meters / 1000;
    return km >= 10 ? '${km.round()} km' : '${km.toStringAsFixed(1)} km';
  }

  String get _durationLabel {
    final seconds = widget.args.durationSeconds;
    if (seconds == null || seconds <= 0) return '—';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours == 0) return '$minutes dk';
    return minutes == 0 ? '$hours sa' : '$hours sa $minutes dk';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styleType = _styleType;
    final hasRoute = _points.length >= 2;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(widget.args.title, overflow: TextOverflow.ellipsis),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: !hasRoute
                ? _EmptyRouteView(theme: theme)
                : styleType == null
                ? Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : MapWidget(
                    key: const ValueKey('rideRoutePreviewMap'),
                    styleUri: styleType.styleUri(isDark: _isDarkMode),
                    onMapCreated: (map) => unawaited(_onMapCreated(map)),
                    onStyleLoadedListener: (data) =>
                        unawaited(_onStyleLoaded(data)),
                    cameraOptions: CameraOptions(
                      center: _points.first,
                      zoom: 9,
                    ),
                  ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildInfoCard(theme, hasRoute: hasRoute),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(ThemeData theme, {required bool hasRoute}) {
    final cs = theme.colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: cs.surface.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _endpointRow(
              theme,
              color: const Color(0xFF3DDC84),
              label: widget.args.startLabel,
            ),
            const SizedBox(height: 8),
            _endpointRow(
              theme,
              color: const Color(0xFFFF5252),
              label: widget.args.endLabel,
            ),
            if (hasRoute) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  _statChip(theme, Icons.straighten_rounded, _distanceLabel),
                  const SizedBox(width: 10),
                  _statChip(theme, Icons.schedule_rounded, _durationLabel),
                ],
              ),
            ],
            if (widget.onStartNavigation != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.onStartNavigation,
                  icon: const Icon(Icons.navigation_rounded),
                  label: Text(AppLocalizations.of(context)!.startNavigationAction),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _endpointRow(
    ThemeData theme, {
    required Color color,
    required String label,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label.isEmpty ? '—' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMedium.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statChip(ThemeData theme, IconData icon, String value) {
    final cs = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            value,
            style: AppTextStyles.bodySmall.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRouteView extends StatelessWidget {
  final ThemeData theme;
  const _EmptyRouteView({required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Container(
      color: cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.route_outlined,
              size: 56,
              color: cs.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.noRouteDrawnForRide,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
