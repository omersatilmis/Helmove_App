/// GPX dosyasından çıkarılan tek bir nokta.
///
/// [elevationMeters] ve [time] GPX'te opsiyoneldir; `<rte>` (planlanan rota)
/// dosyalarında genelde yoktur, `<trk>` (kaydedilmiş iz) dosyalarında olur.
class GpxPoint {
  final double lat;
  final double lng;
  final double? elevationMeters;
  final DateTime? time;

  /// `<extensions>` içindeki hız (m/s). Üretici bağımlı, çoğu dosyada yok.
  final double? speedMps;

  const GpxPoint({
    required this.lat,
    required this.lng,
    this.elevationMeters,
    this.time,
    this.speedMps,
  });
}

/// GPX `<wpt>` — bağımsız işaret noktası. İçe aktarmada durağa dönüşür.
class GpxWaypoint {
  final double lat;
  final double lng;
  final String? name;

  const GpxWaypoint({required this.lat, required this.lng, this.name});
}

/// Noktaların hangi GPX elemanından geldiği.
enum GpxSourceKind {
  /// `<trk>` — kaydedilmiş iz (zaman damgası içerebilir).
  track,

  /// `<rte>` — planlanan rota.
  route,

  /// Yalnızca `<wpt>` vardı; çizili bir güzergâh yok, işaret noktaları
  /// sırayla birleştirildi.
  waypointsOnly,
}

/// Parse edilmiş GPX dosyası — UI ve dönüştürücüler bunun üzerinden çalışır.
class GpxDocument {
  /// `<metadata><name>` → `<trk><name>` → `<rte><name>` önceliğiyle.
  final String? name;
  final GpxSourceKind kind;

  /// Güzergâh noktaları (çoklu segment birleştirilmiş halde).
  final List<GpxPoint> points;

  /// Bağımsız işaret noktaları — duraklara dönüşür.
  final List<GpxWaypoint> waypoints;

  /// İlk `<time>` — dosyada zaman yoksa null.
  final DateTime? startedAt;

  /// Sadeleştirme öncesi ham nokta sayısı. UI "12.402 noktadan sadeleştirildi"
  /// diyebilsin diye korunur.
  final int rawPointCount;

  /// Kaç ayrı `<trkseg>`/`<trk>` birleştirildi. 1'den büyükse UI bilgi verir.
  final int segmentCount;

  const GpxDocument({
    this.name,
    required this.kind,
    required this.points,
    this.waypoints = const [],
    this.startedAt,
    required this.rawPointCount,
    this.segmentCount = 1,
  });

  bool get isSimplified => rawPointCount > points.length;
}
