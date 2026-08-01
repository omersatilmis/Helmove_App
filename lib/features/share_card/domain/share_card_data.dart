import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show Point, Position;

import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Paylaşım kartını besleyen view-model.
///
/// Üç kaynaktan doldurulabilir (sürüş, paylaşılan rota, kayıtlı rota); kart
/// bunların hiçbirine bağımlı değil. Geometri tipi olarak projenin de facto
/// standardı olan Mapbox [Point] kullanılır — `PolylineCodec` ve
/// `RouteGeometry` doğrudan bu tip üzerinde çalışıyor.
///
/// [title]/[routeLabel] görselde ÇİZİLMEZ (kart yalnız iz + stat + marka
/// gösterir); paylaşım metninde ve dosya adında kullanılır.
class ShareCardData {
  final String title;

  /// "Ankara → Çamlıdere" — paylaşım metni için.
  final String routeLabel;

  final double distanceKm;
  final int durationSeconds;
  final double? avgSpeedKmh;
  final double? maxSpeedKmh;

  /// Rota izi. Boş/tek noktalı olabilir — kart bu durumda filigrana düşer.
  final List<Point> trace;

  /// Fotoğraf varyantı için hazır görsel (paylaşılan rotanın ilk fotoğrafı).
  final String? initialPhotoUrl;

  const ShareCardData({
    required this.title,
    required this.routeLabel,
    required this.distanceKm,
    required this.durationSeconds,
    this.avgSpeedKmh,
    this.maxSpeedKmh,
    required this.trace,
    this.initialPhotoUrl,
  });

  /// Kaydedilmiş sürüş. Geometri için **ham `points` kullanılır**:
  /// `ride.polyline` precision 5, projedeki diğer her şey 6 — karıştırmak
  /// 10 kat koordinat hatası verir (bkz. `gpx_writer.dart`).
  factory ShareCardData.fromRide(RideEntity ride) {
    return ShareCardData(
      title: ride.routeLabel.isNotEmpty ? ride.routeLabel : ride.title,
      routeLabel: ride.routeLabel,
      distanceKm: ride.distanceKm,
      durationSeconds: ride.durationSeconds,
      avgSpeedKmh: ride.avgSpeedKmh,
      maxSpeedKmh: ride.maxSpeedKmh,
      trace: ride.points
          .map((p) => Point(coordinates: Position(p.longitude, p.latitude)))
          .toList(),
    );
  }

  /// Paylaşılan rota. `polyline` yalnızca DETAY isteğinde dolu gelir; feed
  /// entity'siyle çağrılırsa iz boş kalır (çağıran taraf detayı çekmeli).
  factory ShareCardData.fromSharedRoute(SharedRouteEntity route) {
    final polyline = route.polyline;
    return ShareCardData(
      title: route.title,
      routeLabel: route.routeLabel,
      distanceKm: route.distanceKm,
      durationSeconds: route.durationSeconds,
      avgSpeedKmh: route.avgSpeedKmh,
      maxSpeedKmh: route.maxSpeedKmh,
      trace: (polyline == null || polyline.isEmpty)
          ? const []
          : PolylineCodec.decode(polyline),
      initialPhotoUrl:
          route.photos.isEmpty ? null : _absoluteOrNull(route.photos.first),
    );
  }

  /// Planlanan (kayıtlı) rota — henüz sürülmediği için hız metrikleri yok.
  factory ShareCardData.fromSavedRoute(SavedRouteEntity route) {
    return ShareCardData(
      title: route.displayTitle,
      routeLabel: route.routeLabel,
      distanceKm: route.distanceKm,
      durationSeconds: route.durationSeconds,
      trace: route.routeGeometry.isEmpty
          ? const []
          : PolylineCodec.decode(route.routeGeometry),
    );
  }

  bool get hasTrace => trace.length >= 2;

  static String? _absoluteOrNull(String? raw) {
    final url = raw.toAbsoluteImageUrl();
    return url.isEmpty ? null : url;
  }
}

// ── Kart formatlayıcıları ────────────────────────────────────────────────────
//
// Entity'lerin `durationFormatted`/`distanceFormatted` getter'ları KULLANILMAZ:
// süre biçimi TR'ye gömülü ('2s 15dk'), paylaşılan görsel ise İngilizce
// kullanıcıda da doğru okunmalı.

/// `2s 15dk` / `2h 15m` — aktif dile göre.
String formatCardDuration(int seconds, AppLocalizations l10n) {
  final duration = Duration(seconds: seconds);
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  return hours > 0 ? l10n.durationHm(hours, minutes) : l10n.durationM(minutes);
}

/// Mesafe sayısı — 10 km altında bir ondalık (`8.4`), üstünde tam sayı (`142`).
/// Kartta birim ayrı puntoda çizildiği için sayı ve birim ayrı tutulur.
String formatCardDistanceValue(double km) =>
    km >= 10 ? km.toStringAsFixed(0) : km.toStringAsFixed(1);

/// Birimiyle birlikte mesafe (`142 km`) — paylaşım metni için.
String formatCardDistance(double km) => '${formatCardDistanceValue(km)} km';

/// Hız değeri — birim ayrı çizildiği için yalnızca sayı.
String formatCardSpeed(double kmh) => kmh.toStringAsFixed(0);
