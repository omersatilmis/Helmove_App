import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/utils/route_geometry.dart';

/// İçe aktarma sınırları ve sadeleştirme politikası.
///
/// Ham GPX izleri 50.000+ nokta içerebilir; bunu olduğu gibi saklamak hem
/// polyline string'ini şişirir hem harita çizimini yavaşlatır. Douglas-Peucker
/// ile şekli koruyarak seyreltiriz.
class GpxImportPolicy {
  const GpxImportPolicy._();

  /// Okumadan önceki dosya boyutu tavanı. Parse sırasında tepe bellek
  /// kabaca dosya boyutunun ~3 katıdır.
  static const int maxFileBytes = 20 * 1024 * 1024;

  /// Saklanacak azami nokta sayısı. 5000 nokta polyline6 olarak ~60 KB eder.
  static const int maxPoints = 5000;

  /// SavedRoute duraklarına dönüştürülecek azami waypoint.
  static const int maxWaypoints = 25;

  /// Başlangıç sadeleştirme toleransı — 5 m şehir içi virajları korur.
  static const double baseEpsilonMeters = 5;

  /// [points] listesini [maxPoints] sınırına indirger.
  ///
  /// 5 m ile başlar, sınırın altına inene kadar toleransı ikiye katlar
  /// (en fazla 8 tur → ~1280 m; sonsuz döngü yok). Zaten sınırın altındaysa
  /// liste olduğu gibi döner (kayıpsız).
  static List<Point> fitToLimit(List<Point> points) {
    if (points.length <= maxPoints) return points;

    var epsilon = baseEpsilonMeters;
    var result = points;
    for (var i = 0; i < 8; i++) {
      result = RouteGeometry.simplify(points, epsilon);
      if (result.length <= maxPoints) return result;
      epsilon *= 2;
    }

    // Sadeleştirme yetmediyse (aşırı yoğun, dağınık iz) eşit aralıklı seyrelt.
    final step = result.length / maxPoints;
    return List<Point>.generate(
      maxPoints,
      (i) => result[(i * step).floor().clamp(0, result.length - 1)],
    );
  }
}
