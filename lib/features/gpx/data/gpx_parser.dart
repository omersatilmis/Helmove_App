import 'package:xml/xml.dart';

import '../domain/entities/gpx_document.dart';
import '../domain/gpx_exception.dart';

/// GPX (GPS Exchange Format) okuyucu — saf, I/O'suz, izole edilebilir.
///
/// Eleman aramaları **namespace-agnostic** yapılır: GPX 1.1
/// (`http://www.topografix.com/GPX/1/1`), GPX 1.0 ve namespace bildirmeyen
/// üreticiler aynı kodla geçsin diye `name.local` üzerinden eşleştirilir.
/// `findAllElements('trkpt')` kullanılmaz — namespace uyuşmazlığında sessizce
/// boş sonuç döner ve dosya "rota içermiyor" sanılır.
class GpxParser {
  const GpxParser._();

  /// [xml] → [GpxDocument]. Okunamayan dosyalarda [GpxException] fırlatır.
  ///
  /// Öncelik: `<trk>` → `<rte>` → yalnız `<wpt>`.
  static GpxDocument parse(String xml) {
    final trimmed = xml.trim();
    if (trimmed.isEmpty) {
      throw const GpxException(GpxErrorType.emptyFile);
    }

    final XmlDocument document;
    try {
      document = XmlDocument.parse(trimmed);
    } on XmlException {
      throw const GpxException(GpxErrorType.notXml);
    }

    final root = document.rootElement;
    if (root.name.local.toLowerCase() != 'gpx') {
      throw const GpxException(GpxErrorType.notGpx);
    }

    final waypoints = _parseWaypoints(root);

    // 1) <trk> — kaydedilmiş iz. Çoklu <trk>/<trkseg> sırayla birleştirilir;
    //    SavedRoute tek polyline tuttuğu için segment sınırı korunamaz.
    final segments = <List<GpxPoint>>[];
    for (final trk in _elements(root, 'trk')) {
      for (final seg in _elements(trk, 'trkseg')) {
        final pts = _parsePoints(seg, 'trkpt');
        if (pts.isNotEmpty) segments.add(pts);
      }
      // Bazı üreticiler <trkseg> kullanmadan doğrudan <trkpt> yazar.
      if (_elements(trk, 'trkseg').isEmpty) {
        final pts = _parsePoints(trk, 'trkpt');
        if (pts.isNotEmpty) segments.add(pts);
      }
    }

    if (segments.isNotEmpty) {
      final merged = segments.expand((s) => s).toList();
      return _build(
        root: root,
        kind: GpxSourceKind.track,
        points: merged,
        waypoints: waypoints,
        segmentCount: segments.length,
        nameFallback: () => _firstName(root, 'trk'),
      );
    }

    // 2) <rte> — planlanan rota.
    final routePoints = <GpxPoint>[];
    var routeSegments = 0;
    for (final rte in _elements(root, 'rte')) {
      final pts = _parsePoints(rte, 'rtept');
      if (pts.isNotEmpty) {
        routePoints.addAll(pts);
        routeSegments++;
      }
    }
    if (routePoints.isNotEmpty) {
      return _build(
        root: root,
        kind: GpxSourceKind.route,
        points: routePoints,
        waypoints: waypoints,
        segmentCount: routeSegments,
        nameFallback: () => _firstName(root, 'rte'),
      );
    }

    // 3) Yalnız <wpt> — çizili güzergâh yok, işaret noktaları sırayla bağlanır.
    if (waypoints.isNotEmpty) {
      final asPoints = waypoints
          .map((w) => GpxPoint(lat: w.lat, lng: w.lng))
          .toList();
      return _build(
        root: root,
        kind: GpxSourceKind.waypointsOnly,
        points: asPoints,
        waypoints: waypoints,
        segmentCount: 1,
        nameFallback: () => null,
      );
    }

    // Hiç koordinat yok: gerçekten boş mu, yoksa hepsi geçersiz miydi?
    final hadAnyPointTag = _elements(root, 'trkpt').isNotEmpty ||
        _elements(root, 'rtept').isNotEmpty ||
        _elements(root, 'wpt').isNotEmpty;
    throw GpxException(
      hadAnyPointTag
          ? GpxErrorType.invalidCoordinates
          : GpxErrorType.noCoordinates,
    );
  }

  static GpxDocument _build({
    required XmlElement root,
    required GpxSourceKind kind,
    required List<GpxPoint> points,
    required List<GpxWaypoint> waypoints,
    required int segmentCount,
    required String? Function() nameFallback,
  }) {
    if (points.length < 2) {
      throw const GpxException(GpxErrorType.tooFewPoints);
    }
    return GpxDocument(
      name: _metadataName(root) ?? nameFallback(),
      kind: kind,
      points: points,
      waypoints: waypoints,
      startedAt: points
          .map((p) => p.time)
          .firstWhere((t) => t != null, orElse: () => null),
      rawPointCount: points.length,
      segmentCount: segmentCount < 1 ? 1 : segmentCount,
    );
  }

  // ── XML yardımcıları (namespace-agnostic) ─────────────────────────────────

  /// [parent] altındaki (tüm derinliklerde) yerel adı [localName] olan
  /// elemanlar.
  static Iterable<XmlElement> _elements(XmlElement parent, String localName) {
    final target = localName.toLowerCase();
    return parent.descendants
        .whereType<XmlElement>()
        .where((e) => e.name.local.toLowerCase() == target);
  }

  static XmlElement? _firstChild(XmlElement parent, String localName) {
    final target = localName.toLowerCase();
    for (final child in parent.childElements) {
      if (child.name.local.toLowerCase() == target) return child;
    }
    return null;
  }

  static String? _metadataName(XmlElement root) {
    final metadata = _firstChild(root, 'metadata');
    if (metadata == null) return null;
    return _cleanText(_firstChild(metadata, 'name')?.innerText);
  }

  static String? _firstName(XmlElement root, String parentLocalName) {
    for (final parent in _elements(root, parentLocalName)) {
      final name = _cleanText(_firstChild(parent, 'name')?.innerText);
      if (name != null) return name;
    }
    return null;
  }

  static String? _cleanText(String? raw) {
    final text = raw?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  /// [parent] altındaki [localName] noktalarını okur. Geçersiz koordinatlı
  /// noktalar sessizce atlanır (tek bozuk satır dosyayı reddetmemeli).
  static List<GpxPoint> _parsePoints(XmlElement parent, String localName) {
    final points = <GpxPoint>[];
    for (final element in _elements(parent, localName)) {
      final lat = _coordinate(element, 'lat');
      final lng = _coordinate(element, 'lon');
      if (lat == null || lng == null) continue;
      if (!_isValidLat(lat) || !_isValidLng(lng)) continue;

      points.add(
        GpxPoint(
          lat: lat,
          lng: lng,
          elevationMeters:
              double.tryParse(_firstChild(element, 'ele')?.innerText ?? ''),
          time: _parseTime(_firstChild(element, 'time')?.innerText),
          speedMps: _parseSpeed(element),
        ),
      );
    }
    return points;
  }

  static List<GpxWaypoint> _parseWaypoints(XmlElement root) {
    final waypoints = <GpxWaypoint>[];
    for (final element in _elements(root, 'wpt')) {
      final lat = _coordinate(element, 'lat');
      final lng = _coordinate(element, 'lon');
      if (lat == null || lng == null) continue;
      if (!_isValidLat(lat) || !_isValidLng(lng)) continue;
      waypoints.add(
        GpxWaypoint(
          lat: lat,
          lng: lng,
          name: _cleanText(_firstChild(element, 'name')?.innerText),
        ),
      );
    }
    return waypoints;
  }

  /// Attribute'ları da namespace'siz eşleştirir (`lat`, `lon`).
  static double? _coordinate(XmlElement element, String localName) {
    final target = localName.toLowerCase();
    for (final attribute in element.attributes) {
      if (attribute.name.local.toLowerCase() == target) {
        return double.tryParse(attribute.value.trim());
      }
    }
    return null;
  }

  static bool _isValidLat(double v) => !v.isNaN && v >= -90 && v <= 90;

  static bool _isValidLng(double v) => !v.isNaN && v >= -180 && v <= 180;

  static DateTime? _parseTime(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    return DateTime.tryParse(text)?.toUtc();
  }

  /// `<extensions>` altında yerel adı `speed` olan ilk eleman (m/s).
  /// Garmin `gpxtpx:speed`, bazı üreticiler düz `speed` yazar.
  static double? _parseSpeed(XmlElement point) {
    final extensions = _firstChild(point, 'extensions');
    if (extensions == null) return null;
    for (final element in _elements(extensions, 'speed')) {
      final value = double.tryParse(element.innerText.trim());
      if (value != null && !value.isNaN && value >= 0) return value;
    }
    return null;
  }
}
