import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/features/gpx/data/gpx_parser.dart';
import 'package:helmove/features/gpx/data/gpx_writer.dart';
import 'package:helmove/features/gpx/domain/entities/gpx_document.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/routes/domain/entities/route_owner_entity.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';

RideEntity _ride() => RideEntity(
      id: 7,
      title: 'Sahil Turu',
      startedAt: DateTime.utc(2026, 5, 1, 8),
      endedAt: DateTime.utc(2026, 5, 1, 9),
      distanceKm: 12.4,
      durationSeconds: 3600,
      startCity: 'Kadıköy',
      endCity: 'Şile',
      points: [
        RidePoint(
          latitude: 41.01,
          longitude: 29.01,
          timestamp: DateTime.utc(2026, 5, 1, 8),
          speedKmh: 45,
        ),
        RidePoint(
          latitude: 41.02,
          longitude: 29.02,
          timestamp: DateTime.utc(2026, 5, 1, 8, 5),
          speedKmh: 72,
        ),
        RidePoint(
          latitude: 41.03,
          longitude: 29.03,
          timestamp: DateTime.utc(2026, 5, 1, 8, 10),
        ),
      ],
      // Kasıtlı olarak precision 5'lik bir polyline: writer bunu KULLANMAMALI.
      polyline: 'bozuk-polyline-kullanilmamali',
    );

SavedRouteEntity _savedRoute() {
  final geometry = PolylineCodec.encode([
    Point(coordinates: Position(29.0, 41.0)),
    Point(coordinates: Position(29.1, 41.1)),
    Point(coordinates: Position(29.2, 41.2)),
  ]);
  return SavedRouteEntity(
    id: 3,
    name: 'Ev → İş',
    startLabel: 'Ev',
    startLat: 41.0,
    startLng: 29.0,
    endLabel: 'İş',
    endLat: 41.2,
    endLng: 29.2,
    stops: const [SavedRouteStop(lat: 41.1, lng: 29.1, label: 'Kahve')],
    routeGeometry: geometry,
    distanceMeters: 15000,
    durationSeconds: 1800,
    savedAt: DateTime.utc(2026, 5, 1),
  );
}

SharedRouteEntity _sharedRoute({String? polyline}) => SharedRouteEntity(
      id: 9,
      title: 'Dağ Yolu',
      distanceKm: 40,
      durationSeconds: 5400,
      startLat: 40.0,
      startLng: 28.0,
      endLat: 40.5,
      endLng: 28.5,
      polyline: polyline,
      createdAt: DateTime.utc(2026, 4, 1),
      owner: const RouteOwnerEntity(id: 1, displayName: 'Emre'),
    );

void main() {
  group('fromRide', () {
    test('round-trip: yazılan GPX geri okununca aynı noktaları verir', () {
      final ride = _ride();
      final doc = GpxParser.parse(GpxWriter.fromRide(ride));

      expect(doc.kind, GpxSourceKind.track);
      expect(doc.points, hasLength(3));
      for (var i = 0; i < ride.points.length; i++) {
        expect(doc.points[i].lat, closeTo(ride.points[i].latitude, 1e-6));
        expect(doc.points[i].lng, closeTo(ride.points[i].longitude, 1e-6));
      }
    });

    test('zaman damgaları korunur', () {
      final doc = GpxParser.parse(GpxWriter.fromRide(_ride()));
      expect(doc.points.first.time, DateTime.utc(2026, 5, 1, 8));
      expect(doc.startedAt, DateTime.utc(2026, 5, 1, 8));
    });

    test('hız km/s → m/s çevrilir', () {
      final doc = GpxParser.parse(GpxWriter.fromRide(_ride()));
      // 45 km/s = 12.5 m/s
      expect(doc.points.first.speedMps, closeTo(12.5, 0.01));
      // Hızı olmayan nokta null kalır
      expect(doc.points.last.speedMps, isNull);
    });

    test('rakım YAZILMAZ (uygulamada altitude yok)', () {
      final xml = GpxWriter.fromRide(_ride());
      expect(xml.contains('<ele>'), isFalse);
    });

    test('ride.polyline kullanılmaz (precision 5 tuzağı)', () {
      // polyline bilinçli olarak çöp; çıktı yine de doğru koordinatlar içeriyorsa
      // writer ham points kullanıyor demektir.
      final xml = GpxWriter.fromRide(_ride());
      expect(xml.contains('bozuk-polyline-kullanilmamali'), isFalse);
      expect(xml.contains('41.010000'), isTrue);
    });
  });

  group('fromSavedRoute', () {
    test('round-trip: rota noktaları korunur', () {
      final route = _savedRoute();
      final doc = GpxParser.parse(GpxWriter.fromSavedRoute(route));

      expect(doc.kind, GpxSourceKind.route);
      expect(doc.points, hasLength(3));
      expect(doc.points.first.lat, closeTo(41.0, 1e-5));
      expect(doc.points.last.lng, closeTo(29.2, 1e-5));
    });

    test('duraklar <wpt> olarak yazılır', () {
      final doc = GpxParser.parse(GpxWriter.fromSavedRoute(_savedRoute()));
      expect(doc.waypoints, hasLength(1));
      expect(doc.waypoints.first.name, 'Kahve');
      expect(doc.waypoints.first.lat, closeTo(41.1, 1e-5));
    });
  });

  group('fromSharedRoute', () {
    test('polyline yoksa null döner (feed kartından export edilemez)', () {
      expect(GpxWriter.fromSharedRoute(_sharedRoute()), isNull);
    });

    test('polyline varsa <rte> üretir ve yaklaşıklık notu ekler', () {
      final geometry = PolylineCodec.encode([
        Point(coordinates: Position(28.0, 40.0)),
        Point(coordinates: Position(28.5, 40.5)),
      ]);
      final xml = GpxWriter.fromSharedRoute(_sharedRoute(polyline: geometry))!;

      expect(xml.contains('Yaklaşık güzergâh'), isTrue);
      final doc = GpxParser.parse(xml);
      expect(doc.kind, GpxSourceKind.route);
      expect(doc.points, hasLength(2));
    });

    test('tek noktalı polyline null döner', () {
      final geometry =
          PolylineCodec.encode([Point(coordinates: Position(28.0, 40.0))]);
      expect(GpxWriter.fromSharedRoute(_sharedRoute(polyline: geometry)), isNull);
    });
  });

  test('üretilen GPX helmove creator ve 1.1 sürümü taşır', () {
    final xml = GpxWriter.fromRide(_ride());
    expect(xml.contains('creator="helmove"'), isTrue);
    expect(xml.contains('version="1.1"'), isTrue);
    expect(xml.contains('http://www.topografix.com/GPX/1/1'), isTrue);
  });
}
