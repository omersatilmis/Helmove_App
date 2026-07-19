import 'package:xml/xml.dart';

import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';

/// GPX 1.1 üreticisi — saf, I/O'suz.
///
/// **Rakım (`<ele>`) hiç yazılmaz.** Uygulama GPS'ten altitude okumuyor
/// (`ride_recording_service_impl.dart` yalnız lat/lng/ts/speed alıyor); 0
/// yazmak Strava/Garmin'de "0 m tırmanış" yerine hatalı profil üretir —
/// alanı hiç yazmamak doğru davranıştır.
class GpxWriter {
  const GpxWriter._();

  static const _gpxNs = 'http://www.topografix.com/GPX/1/1';
  static const _xsiNs = 'http://www.w3.org/2001/XMLSchema-instance';
  static const _tpxNs = 'http://www.garmin.com/xmlschemas/TrackPointExtension/v1';
  static const _schemaLocation =
      'http://www.topografix.com/GPX/1/1 '
      'http://www.topografix.com/GPX/1/1/gpx.xsd';

  /// Kaydedilmiş sürüş → `<trk>` (zaman damgalı, varsa hız uzantılı).
  ///
  /// [RideEntity.polyline] **kullanılmaz**: ride polyline'ı precision 5,
  /// diğer kaynaklar 6 — karıştırmak 10 kat koordinat hatası verir. Ham
  /// [RideEntity.points] tek doğru kaynaktır.
  static String fromRide(RideEntity ride) {
    return _document(
      name: ride.title,
      description: ride.routeLabel.isEmpty ? null : ride.routeLabel,
      time: ride.startedAt,
      body: (builder) {
        builder.element('trk', nest: () {
          builder.element('name', nest: ride.title);
          builder.element('type', nest: 'motorcycling');
          builder.element('trkseg', nest: () {
            for (final point in ride.points) {
              builder.element('trkpt', nest: () {
                builder.attribute('lat', _coord(point.latitude));
                builder.attribute('lon', _coord(point.longitude));
                builder.element(
                  'time',
                  nest: point.timestamp.toUtc().toIso8601String(),
                );
                final speed = point.speedKmh;
                if (speed != null && speed > 0) {
                  builder.element('extensions', nest: () {
                    builder.element('gpxtpx:TrackPointExtension', nest: () {
                      // GPX hızı m/s cinsindendir.
                      builder.element(
                        'gpxtpx:speed',
                        nest: (speed / 3.6).toStringAsFixed(2),
                      );
                    });
                  });
                }
              });
            }
          });
        });
      },
    );
  }

  /// Planlanan rota → `<rte>` + duraklar `<wpt>`.
  ///
  /// Zaman damgası yoktur, bu yüzden `<trk>` uydurmak yerine `rtept` dizisi
  /// yazılır — semantik olarak doğrusu budur.
  static String fromSavedRoute(SavedRouteEntity route) {
    final points = PolylineCodec.decode(route.routeGeometry);
    return _document(
      name: route.displayTitle,
      description: route.routeLabel,
      time: route.savedAt,
      body: (builder) {
        for (final stop in route.stops) {
          builder.element('wpt', nest: () {
            builder.attribute('lat', _coord(stop.lat));
            builder.attribute('lon', _coord(stop.lng));
            if (stop.label != null && stop.label!.isNotEmpty) {
              builder.element('name', nest: stop.label);
            }
          });
        }
        builder.element('rte', nest: () {
          builder.element('name', nest: route.displayTitle);
          for (final point in points) {
            builder.element('rtept', nest: () {
              builder.attribute('lat', _coord(point.coordinates.lat.toDouble()));
              builder.attribute('lon', _coord(point.coordinates.lng.toDouble()));
            });
          }
        });
      },
    );
  }

  /// Paylaşılan rota → `<rte>`.
  ///
  /// Backend polyline'ı Douglas-Peucker ile sadeleştirdiği için bu bir
  /// "yaklaşık güzergâh"tır; not `<desc>`e yazılır. [SharedRouteEntity.polyline]
  /// yalnız DETAY yanıtında doludur — feed kartından çağrılmamalı.
  static String? fromSharedRoute(SharedRouteEntity route) {
    final geometry = route.polyline;
    if (geometry == null || geometry.isEmpty) return null;

    final points = PolylineCodec.decode(geometry);
    if (points.length < 2) return null;

    return _document(
      name: route.title,
      description: [
        if (route.routeLabel.isNotEmpty) route.routeLabel,
        'Yaklaşık güzergâh (sadeleştirilmiş)',
      ].join(' · '),
      time: route.createdAt,
      body: (builder) {
        builder.element('rte', nest: () {
          builder.element('name', nest: route.title);
          for (final point in points) {
            builder.element('rtept', nest: () {
              builder.attribute('lat', _coord(point.coordinates.lat.toDouble()));
              builder.attribute('lon', _coord(point.coordinates.lng.toDouble()));
            });
          }
        });
      },
    );
  }

  // ── Ortak iskelet ──────────────────────────────────────────────────────────

  static String _document({
    required String name,
    String? description,
    required DateTime time,
    required void Function(XmlBuilder) body,
  }) {
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="UTF-8"');
    builder.element('gpx', nest: () {
      builder.attribute('version', '1.1');
      builder.attribute('creator', 'helmove');
      builder.attribute('xmlns', _gpxNs);
      builder.attribute('xmlns:xsi', _xsiNs);
      builder.attribute('xmlns:gpxtpx', _tpxNs);
      builder.attribute('xsi:schemaLocation', _schemaLocation);

      builder.element('metadata', nest: () {
        builder.element('name', nest: name);
        if (description != null && description.isNotEmpty) {
          builder.element('desc', nest: description);
        }
        builder.element('time', nest: time.toUtc().toIso8601String());
      });

      body(builder);
    });

    return builder.buildDocument().toXmlString(pretty: true, indent: '  ');
  }

  /// GPX koordinatları için 6 ondalık (~11 cm) yeterli ve standarttır.
  static String _coord(double value) => value.toStringAsFixed(6);
}
