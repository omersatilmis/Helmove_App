import 'dart:math' as math;

import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'polyline_codec.dart';

/// Bir noktanın polyline üzerindeki izdüşümü.
class PolylineProjection {
  /// İzdüşümün düştüğü segmentin başlangıç index'i ([segmentIndex],
  /// [segmentIndex] + 1 noktaları arası).
  final int segmentIndex;

  /// Segment üzerindeki oran (0..1).
  final double t;

  /// Polyline üzerindeki en yakın nokta.
  final Point snapped;

  /// Sorgulanan noktanın polyline'a dik mesafesi (metre).
  final double distanceMeters;

  /// Polyline'ın başından [snapped]'e kadar olan mesafe (metre).
  final double traveledMeters;

  const PolylineProjection({
    required this.segmentIndex,
    required this.t,
    required this.snapped,
    required this.distanceMeters,
    required this.traveledMeters,
  });
}

/// Rota geometrisi hesapları — navigasyonun off-route tespiti, güzergâh
/// koridoru üretimi ve rejoin noktası seçimi bunların üzerine kurulur.
///
/// Tüm fonksiyonlar saf (yan etkisiz); kısa segmentlerde equirectangular
/// yaklaşımı kullanılır (<0.1% hata, trig maliyeti düşük).
class RouteGeometry {
  const RouteGeometry._();

  static const double _earthRadiusMeters = 6371008.8;

  /// İki nokta arası haversine mesafesi (metre).
  static double distanceMeters(Point a, Point b) {
    final lat1 = _toRadians(a.coordinates.lat.toDouble());
    final lat2 = _toRadians(b.coordinates.lat.toDouble());
    final dLat = lat2 - lat1;
    final dLng = _toRadians(
      b.coordinates.lng.toDouble() - a.coordinates.lng.toDouble(),
    );

    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return 2 * _earthRadiusMeters * math.asin(math.min(1.0, math.sqrt(h)));
  }

  /// [p] noktasının [a]-[b] doğru parçasına en kısa (dik) mesafesi (metre).
  static double distanceToSegment(Point p, Point a, Point b) {
    return _projectOnSegment(p, a, b).distanceMeters;
  }

  /// [p]'nin [line] polyline'ı üzerindeki en yakın noktası + yol boyu ilerleme.
  ///
  /// [line] boşsa veya tek noktalıysa null döner.
  static PolylineProjection? project(Point p, List<Point> line) {
    if (line.length < 2) return null;

    PolylineProjection? best;
    var traveledToSegmentStart = 0.0;

    for (var i = 0; i < line.length - 1; i++) {
      final segment = _projectOnSegment(p, line[i], line[i + 1]);
      if (best == null || segment.distanceMeters < best.distanceMeters) {
        best = PolylineProjection(
          segmentIndex: i,
          t: segment.t,
          snapped: segment.snapped,
          distanceMeters: segment.distanceMeters,
          traveledMeters: traveledToSegmentStart + segment.alongMeters,
        );
      }
      traveledToSegmentStart += distanceMeters(line[i], line[i + 1]);
    }

    return best;
  }

  /// [from] izdüşümünden [aheadMeters] ileride, polyline üzerindeki nokta.
  ///
  /// Rota biterse son nokta döner — çağıran tarafın "sona ne kadar kaldı"
  /// kontrolünü ayrıca yapması beklenir.
  static ({Point point, int index}) pointAhead(
    List<Point> line,
    PolylineProjection from,
    double aheadMeters,
  ) {
    if (line.length < 2) {
      return (point: line.isEmpty ? _origin : line.first, index: 0);
    }

    var remaining = aheadMeters;
    var cursor = from.snapped;

    for (var i = from.segmentIndex; i < line.length - 1; i++) {
      final segmentEnd = line[i + 1];
      final segmentLength = distanceMeters(cursor, segmentEnd);
      if (segmentLength >= remaining) {
        final ratio = segmentLength == 0 ? 0.0 : remaining / segmentLength;
        return (point: _lerp(cursor, segmentEnd, ratio), index: i);
      }
      remaining -= segmentLength;
      cursor = segmentEnd;
    }

    return (point: line.last, index: line.length - 1);
  }

  /// Nokta listesinin sınırlayıcı kutusu (bbox). Boş listede `null`.
  ///
  /// Rotayı bir çerçeveye sığdırmak için kullanılır (paylaşım kartındaki iz
  /// çizimi). Tek noktalı/dejenere listede min == max döner — çağıran taraf
  /// sıfıra bölmeye karşı kendi guard'ını koymalı.
  static ({double minLat, double maxLat, double minLng, double maxLng})? bounds(
    List<Point> line,
  ) {
    if (line.isEmpty) return null;
    var minLat = double.infinity, maxLat = -double.infinity;
    var minLng = double.infinity, maxLng = -double.infinity;
    for (final p in line) {
      final lat = p.coordinates.lat.toDouble();
      final lng = p.coordinates.lng.toDouble();
      if (lat < minLat) minLat = lat;
      if (lat > maxLat) maxLat = lat;
      if (lng < minLng) minLng = lng;
      if (lng > maxLng) maxLng = lng;
    }
    return (minLat: minLat, maxLat: maxLat, minLng: minLng, maxLng: maxLng);
  }

  /// Polyline'ın toplam uzunluğu (metre).
  static double totalLength(List<Point> line) {
    var total = 0.0;
    for (var i = 0; i < line.length - 1; i++) {
      total += distanceMeters(line[i], line[i + 1]);
    }
    return total;
  }

  /// Douglas–Peucker sadeleştirmesi. [epsilonMeters] toleransı.
  static List<Point> simplify(List<Point> line, double epsilonMeters) {
    if (line.length < 3) return List<Point>.from(line);

    var maxDistance = 0.0;
    var index = 0;
    for (var i = 1; i < line.length - 1; i++) {
      final d = distanceToSegment(line[i], line.first, line.last);
      if (d > maxDistance) {
        maxDistance = d;
        index = i;
      }
    }

    if (maxDistance <= epsilonMeters) {
      return [line.first, line.last];
    }

    final left = simplify(line.sublist(0, index + 1), epsilonMeters);
    final right = simplify(line.sublist(index), epsilonMeters);
    // right'ın ilk elemanı left'in sonuncusuyla aynı — tekrarı at.
    return [...left, ...right.skip(1)];
  }

  /// Rota geometrisinden, Directions isteğine waypoint olarak enjekte
  /// edilecek "güzergâh koridoru" üretir.
  ///
  /// Şekli korumak için Douglas–Peucker kullanılır (eşit aralıklı örnekleme
  /// düz kesimlerde nokta harcar, keskin virajlarda ise güzergâhı kaçırır).
  /// Sabit epsilon her rota uzunluğunda iyi sonuç vermediğinden, hedef nokta
  /// sayısına binary search yapılır.
  ///
  /// [targetMid] üretilecek ara nokta sayısı (baş/son hariç). Mapbox
  /// Directions toplam 25 koordinat kabul eder; varsayılan 12 güvenli marj
  /// bırakır (reroute sırasında +1 rejoin noktası eklenebiliyor).
  ///
  /// [minSpacingMeters] birbirine bu mesafeden yakın noktalar elenir —
  /// Directions çok yakın waypoint'lerde U dönüşü üretmeye eğilimlidir.
  static List<Point> corridorFrom(
    List<Point> geometry, {
    int targetMid = 12,
    double minSpacingMeters = 300,
  }) {
    if (geometry.length <= 2 || targetMid <= 0) return const [];

    var lo = 10.0;
    var hi = 2000.0;
    var best = <Point>[];

    for (var i = 0; i < 12; i++) {
      final epsilon = (lo + hi) / 2;
      final simplified = simplify(geometry, epsilon);
      final mid = simplified.length - 2; // baş ve son hariç

      if (mid > targetMid) {
        lo = epsilon; // daha agresif sadeleştir
      } else {
        best = simplified;
        hi = epsilon; // daha az sadeleştir, detay kazan
      }
    }

    if (best.length <= 2) {
      best = simplify(geometry, hi);
    }

    final mid = best.length <= 2
        ? const <Point>[]
        : best.sublist(1, best.length - 1);

    return _enforceSpacing(
      mid,
      start: geometry.first,
      end: geometry.last,
      minSpacingMeters: minSpacingMeters,
      maxCount: targetMid,
    );
  }

  /// Backend'in encoded polyline'ından ([GroupRideEntity.routeGeometry])
  /// doğrudan güzergâh kısıtı üretir — decode + [corridorFrom] sarmalayıcısı.
  /// Grup rotasını haritaya taşıyan her yer (grup sayfası, rota önizleme) aynı
  /// ara noktaları kullansın diye burada toplandı.
  static List<Point> corridorFromEncoded(String? encodedGeometry) {
    if (encodedGeometry == null || encodedGeometry.isEmpty) return const [];
    final decoded = PolylineCodec.decode(encodedGeometry);
    if (decoded.length <= 2) return const [];
    return corridorFrom(decoded);
  }

  // ── Yardımcılar ────────────────────────────────────────────────────────────

  /// Birbirine ve uçlara çok yakın noktaları eler, üst sınırı uygular.
  static List<Point> _enforceSpacing(
    List<Point> points, {
    required Point start,
    required Point end,
    required double minSpacingMeters,
    required int maxCount,
  }) {
    final kept = <Point>[];
    for (final p in points) {
      if (distanceMeters(p, start) < minSpacingMeters) continue;
      if (distanceMeters(p, end) < minSpacingMeters) continue;
      if (kept.isNotEmpty &&
          distanceMeters(p, kept.last) < minSpacingMeters) {
        continue;
      }
      kept.add(p);
      if (kept.length >= maxCount) break;
    }
    return kept;
  }

  /// Segment üzerine izdüşüm — equirectangular düzlemde çalışır.
  static _SegmentProjection _projectOnSegment(Point p, Point a, Point b) {
    final latRef = _toRadians(a.coordinates.lat.toDouble());
    final cosLat = math.cos(latRef);

    // Dereceleri yerel düzleme çevir (x doğu, y kuzey).
    double x(Point q) => q.coordinates.lng.toDouble() * cosLat;
    double y(Point q) => q.coordinates.lat.toDouble();

    final ax = x(a), ay = y(a);
    final bx = x(b), by = y(b);
    final px = x(p), py = y(p);

    final dx = bx - ax;
    final dy = by - ay;
    final lengthSquared = dx * dx + dy * dy;

    double t;
    if (lengthSquared == 0) {
      t = 0;
    } else {
      t = ((px - ax) * dx + (py - ay) * dy) / lengthSquared;
      t = t.clamp(0.0, 1.0);
    }

    final snapped = Point(
      coordinates: Position(
        a.coordinates.lng.toDouble() +
            (b.coordinates.lng.toDouble() - a.coordinates.lng.toDouble()) * t,
        a.coordinates.lat.toDouble() +
            (b.coordinates.lat.toDouble() - a.coordinates.lat.toDouble()) * t,
      ),
    );

    return _SegmentProjection(
      t: t,
      snapped: snapped,
      distanceMeters: distanceMeters(p, snapped),
      alongMeters: distanceMeters(a, snapped),
    );
  }

  static Point _lerp(Point a, Point b, double t) {
    return Point(
      coordinates: Position(
        a.coordinates.lng.toDouble() +
            (b.coordinates.lng.toDouble() - a.coordinates.lng.toDouble()) * t,
        a.coordinates.lat.toDouble() +
            (b.coordinates.lat.toDouble() - a.coordinates.lat.toDouble()) * t,
      ),
    );
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;

  static final Point _origin = Point(coordinates: Position(0, 0));
}

class _SegmentProjection {
  final double t;
  final Point snapped;
  final double distanceMeters;
  final double alongMeters;

  const _SegmentProjection({
    required this.t,
    required this.snapped,
    required this.distanceMeters,
    required this.alongMeters,
  });
}
