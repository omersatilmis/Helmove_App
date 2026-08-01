import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/core/utils/route_geometry.dart';
import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/features/map/presentation/models/route_planner_args.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';

import 'entities/gpx_document.dart';
import 'gpx_import_policy.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [GpxDocument] → uygulamanın rota modelleri.
///
/// GPX bir waypoint dizisidir; uygulamada bunun karşılığı **SavedRoute**'tur
/// (başlangıç + duraklar + bitiş + polyline6). Ride'a yazmak yanlış olurdu:
/// Ride "gerçekten sürüldü" semantiği taşır ve istatistiklere karışır.
class GpxRouteMapper {
  const GpxRouteMapper._();

  /// Kaydedilmemiş taslak (id: 0). Backend id + routeImageUrl'lü halini döner.
  static SavedRouteEntity toSavedRouteDraft(
    GpxDocument document, {
    required AppLocalizations l10n,
    String? overrideName,
  }) {
    final points = _fittedPoints(document);
    final distanceMeters = RouteGeometry.totalLength(points);

    return SavedRouteEntity(
      id: 0,
      name: _resolveName(document, overrideName),
      // GPX'te uç noktaların adı yok; reverse geocoding YAPILMAZ (offline
      // çalışsın ve ek Mapbox maliyeti çıkmasın).
      startLabel: l10n.routeStart,
      startLat: points.first.coordinates.lat.toDouble(),
      startLng: points.first.coordinates.lng.toDouble(),
      endLabel: l10n.routeFinish,
      endLat: points.last.coordinates.lat.toDouble(),
      endLng: points.last.coordinates.lng.toDouble(),
      stops: _stops(document),
      routeGeometry: PolylineCodec.encode(points),
      distanceMeters: distanceMeters,
      durationSeconds: _durationSeconds(document, distanceMeters),
      savedAt: DateTime.now(),
    );
  }

  /// Kaydetmeden haritada açmak için. `corridor` sayesinde Directions
  /// GPX'in güzergâhını takip eder ve üzerinden navigasyon başlatılabilir
  /// (grup sürüşü "Haritada Göster" ile aynı desen).
  static RoutePlannerArgs toPlannerArgs(
    GpxDocument document, {
    required AppLocalizations l10n,
    String? overrideName,
  }) {
    final points = _fittedPoints(document);
    final name = _resolveName(document, overrideName);

    return RoutePlannerArgs(
      start: LocationEntity(
        point: points.first,
        label: name == null
            ? l10n.routeStart
            : '$name — ${l10n.routeStart}',
      ),
      end: LocationEntity(
        point: points.last,
        label: name == null
            ? l10n.routeFinish
            : '$name — ${l10n.routeFinish}',
      ),
      corridor: RouteGeometry.corridorFrom(points),
      // Harita sekmesindeki "geçici rota" şeridinde görünür.
      label: name ?? l10n.gpxRouteDefaultName,
    );
  }

  /// Toplam mesafe (metre) — önizleme özeti için.
  static double distanceMeters(GpxDocument document) =>
      RouteGeometry.totalLength(_fittedPoints(document));

  /// Sadeleştirilmiş nokta sayısı — önizlemede "X noktadan sadeleştirildi".
  static int fittedPointCount(GpxDocument document) =>
      _fittedPoints(document).length;

  // ── Yardımcılar ────────────────────────────────────────────────────────────

  static List<Point> _fittedPoints(GpxDocument document) {
    final raw = document.points
        .map((p) => Point(coordinates: Position(p.lng, p.lat)))
        .toList();
    return GpxImportPolicy.fitToLimit(raw);
  }

  static String? _resolveName(GpxDocument document, String? overrideName) {
    final override = overrideName?.trim();
    if (override != null && override.isNotEmpty) return override;
    final name = document.name?.trim();
    return (name == null || name.isEmpty) ? null : name;
  }

  static List<SavedRouteStop> _stops(GpxDocument document) {
    // waypointsOnly'de işaret noktaları zaten güzergâhın kendisi — tekrar
    // durak olarak eklemek anlamsız olur.
    if (document.kind == GpxSourceKind.waypointsOnly) return const [];

    return document.waypoints
        .take(GpxImportPolicy.maxWaypoints)
        .map((w) => SavedRouteStop(lat: w.lat, lng: w.lng, label: w.name))
        .toList();
  }

  /// GPX'te zaman varsa gerçek süre, yoksa 60 km/s varsayımıyla tahmin.
  static int _durationSeconds(GpxDocument document, double distanceMeters) {
    final times = document.points
        .map((p) => p.time)
        .whereType<DateTime>()
        .toList();
    if (times.length >= 2) {
      final seconds = times.last.difference(times.first).inSeconds;
      if (seconds > 0) return seconds;
    }
    return (distanceMeters / 1000 / 60 * 3600).round();
  }
}
