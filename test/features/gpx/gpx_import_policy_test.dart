import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/features/gpx/domain/gpx_import_policy.dart';

Point _p(double lng, double lat) => Point(coordinates: Position(lng, lat));

void main() {
  group('fitToLimit', () {
    test('sınırın altındaki liste dokunulmadan döner (kayıpsız)', () {
      final points = [for (var i = 0; i < 100; i++) _p(29 + i * 0.001, 41)];
      final result = GpxImportPolicy.fitToLimit(points);
      expect(identical(result, points), isTrue);
    });

    test('50.000 noktalı gerçekçi iz sınırın altına iner', () {
      // Sinüzoidal (yoğun şekil bilgisi içeren) uzun iz — en zor durum.
      final points = [
        for (var i = 0; i < 50000; i++)
          _p(29 + i * 0.0002, 41 + math.sin(i / 40) * 0.01),
      ];

      final stopwatch = Stopwatch()..start();
      final result = GpxImportPolicy.fitToLimit(points);
      stopwatch.stop();

      expect(result.length, lessThanOrEqualTo(GpxImportPolicy.maxPoints));
      expect(result.length, greaterThan(1));
      // Sonsuz döngü / patolojik yavaşlık koruması.
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 20)));
    });

    test('uç noktalar korunur (rota başı ve sonu kaymaz)', () {
      final points = [
        for (var i = 0; i < 20000; i++)
          _p(29 + i * 0.0001, 41 + math.sin(i / 30) * 0.02),
      ];
      final result = GpxImportPolicy.fitToLimit(points);

      expect(result.first.coordinates.lng, closeTo(points.first.coordinates.lng.toDouble(), 1e-9));
      expect(result.first.coordinates.lat, closeTo(points.first.coordinates.lat.toDouble(), 1e-9));
      expect(result.last.coordinates.lng, closeTo(points.last.coordinates.lng.toDouble(), 1e-9));
    });

    test('düz uzun çizgi agresif sadeleşir ama en az 2 nokta kalır', () {
      final points = [for (var i = 0; i < 30000; i++) _p(29 + i * 0.0001, 41)];
      final result = GpxImportPolicy.fitToLimit(points);
      expect(result.length, greaterThanOrEqualTo(2));
      expect(result.length, lessThanOrEqualTo(GpxImportPolicy.maxPoints));
    });
  });
}
