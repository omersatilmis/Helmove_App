import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/utils/route_geometry.dart';

Point p(double lng, double lat) => Point(coordinates: Position(lng, lat));

void main() {
  group('distanceMeters', () {
    test('bilinen mesafeyi makul hata payıyla verir', () {
      // İstanbul Taksim → Kadıköy, ~5.4 km.
      final taksim = p(28.9850, 41.0370);
      final kadikoy = p(29.0257, 41.0055);
      final d = RouteGeometry.distanceMeters(taksim, kadikoy);
      expect(d, greaterThan(4500));
      expect(d, lessThan(6500));
    });

    test('aynı nokta için sıfır', () {
      expect(RouteGeometry.distanceMeters(p(29, 41), p(29, 41)), lessThan(0.01));
    });
  });

  group('distanceToSegment', () {
    test('segmentin ortasına dik mesafe', () {
      // Ekvatora yakın, doğu-batı uzanan bir segment.
      final a = p(0.0, 0.0);
      final b = p(0.02, 0.0);
      // Segmentin ortasının ~111 m kuzeyi (0.001 derece enlem).
      final off = p(0.01, 0.001);
      final d = RouteGeometry.distanceToSegment(off, a, b);
      expect(d, greaterThan(100));
      expect(d, lessThan(120));
    });

    test('segment dışına düşen nokta uç noktaya kelepçelenir', () {
      final a = p(0.0, 0.0);
      final b = p(0.01, 0.0);
      final beyond = p(0.03, 0.0); // b'nin ~2200 m doğusu
      final d = RouteGeometry.distanceToSegment(beyond, a, b);
      final toB = RouteGeometry.distanceMeters(beyond, b);
      expect((d - toB).abs(), lessThan(1.0));
    });
  });

  group('project', () {
    final line = [p(0.0, 0.0), p(0.01, 0.0), p(0.02, 0.0)];

    test('iki noktadan az polyline null döner', () {
      expect(RouteGeometry.project(p(0, 0), [p(0, 0)]), isNull);
    });

    test('doğru segmenti ve ilerlemeyi bulur', () {
      // İkinci segmentin ortası.
      final proj = RouteGeometry.project(p(0.015, 0.0), line)!;
      expect(proj.segmentIndex, 1);
      expect(proj.distanceMeters, lessThan(1.0));

      final firstSegment = RouteGeometry.distanceMeters(line[0], line[1]);
      final expected = firstSegment * 1.5;
      expect((proj.traveledMeters - expected).abs(), lessThan(5.0));
    });

    test('rotadan sapan nokta için dik mesafeyi verir', () {
      final proj = RouteGeometry.project(p(0.01, 0.001), line)!;
      expect(proj.distanceMeters, greaterThan(100));
      expect(proj.distanceMeters, lessThan(120));
    });
  });

  group('pointAhead', () {
    final line = [p(0.0, 0.0), p(0.01, 0.0), p(0.02, 0.0)];

    test('ileri mesafe rotanın içindeyse doğru noktayı verir', () {
      final proj = RouteGeometry.project(p(0.0, 0.0), line)!;
      final total = RouteGeometry.totalLength(line);
      final ahead = RouteGeometry.pointAhead(line, proj, total / 2);
      // Yolun yarısı ≈ ikinci nokta.
      expect(
        RouteGeometry.distanceMeters(ahead.point, line[1]),
        lessThan(10.0),
      );
    });

    test('rota biterse son noktayı verir', () {
      final proj = RouteGeometry.project(p(0.0, 0.0), line)!;
      final ahead = RouteGeometry.pointAhead(line, proj, 999999);
      expect(ahead.point.coordinates.lng, closeTo(0.02, 1e-9));
    });
  });

  group('corridorFrom', () {
    test('düz çizgide ara nokta üretmez (şekil bilgisi yok)', () {
      final straight = [
        for (var i = 0; i <= 50; i++) p(i * 0.001, 0.0),
      ];
      final corridor = RouteGeometry.corridorFrom(straight);
      expect(corridor, isEmpty);
    });

    test('keskin dönüşü koruyacak nokta üretir', () {
      // L şeklinde: doğuya git, sonra kuzeye dön.
      final elbow = <Point>[
        for (var i = 0; i <= 20; i++) p(i * 0.002, 0.0),
        for (var i = 1; i <= 20; i++) p(0.04, i * 0.002),
      ];
      final corridor = RouteGeometry.corridorFrom(elbow);
      expect(corridor, isNotEmpty);
      // Dönüş noktasına yakın en az bir waypoint olmalı.
      final corner = p(0.04, 0.0);
      final nearCorner = corridor.any(
        (c) => RouteGeometry.distanceMeters(c, corner) < 600,
      );
      expect(nearCorner, isTrue);
    });

    test('targetMid üst sınırına uyar', () {
      // Zigzag: çok sayıda şekil bilgisi içerir.
      final zigzag = <Point>[
        for (var i = 0; i <= 100; i++)
          p(i * 0.002, (i.isEven ? 0.004 : -0.004)),
      ];
      final corridor = RouteGeometry.corridorFrom(zigzag, targetMid: 12);
      expect(corridor.length, lessThanOrEqualTo(12));
    });

    test('uçlara çok yakın noktaları eler', () {
      final elbow = <Point>[
        for (var i = 0; i <= 20; i++) p(i * 0.002, 0.0),
        for (var i = 1; i <= 20; i++) p(0.04, i * 0.002),
      ];
      final corridor = RouteGeometry.corridorFrom(
        elbow,
        minSpacingMeters: 300,
      );
      for (final c in corridor) {
        expect(
          RouteGeometry.distanceMeters(c, elbow.first),
          greaterThanOrEqualTo(300),
        );
        expect(
          RouteGeometry.distanceMeters(c, elbow.last),
          greaterThanOrEqualTo(300),
        );
      }
    });

    test('iki noktalı geometri için boş döner', () {
      expect(RouteGeometry.corridorFrom([p(0, 0), p(0.01, 0)]), isEmpty);
    });
  });
}
