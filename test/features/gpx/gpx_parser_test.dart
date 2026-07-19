import 'package:flutter_test/flutter_test.dart';

import 'package:helmove/features/gpx/data/gpx_parser.dart';
import 'package:helmove/features/gpx/domain/entities/gpx_document.dart';
import 'package:helmove/features/gpx/domain/gpx_exception.dart';

/// GPX 1.1 — Garmin/Strava'nın ürettiği tipik iz.
const _gpx11Track = '''
<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="Garmin" xmlns="http://www.topografix.com/GPX/1/1"
     xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">
  <metadata><name>Sahil Turu</name></metadata>
  <trk>
    <name>Track 1</name>
    <trkseg>
      <trkpt lat="41.0100" lon="29.0100">
        <ele>42.5</ele>
        <time>2026-05-01T08:00:00Z</time>
        <extensions><gpxtpx:TrackPointExtension><gpxtpx:speed>12.5</gpxtpx:speed></gpxtpx:TrackPointExtension></extensions>
      </trkpt>
      <trkpt lat="41.0200" lon="29.0200"><time>2026-05-01T08:05:00Z</time></trkpt>
      <trkpt lat="41.0300" lon="29.0300"><time>2026-05-01T08:10:00Z</time></trkpt>
    </trkseg>
  </trk>
</gpx>
''';

/// GPX 1.0 — farklı namespace, metadata yok.
const _gpx10Track = '''
<?xml version="1.0"?>
<gpx version="1.0" creator="EskiCihaz" xmlns="http://www.topografix.com/GPX/1/0">
  <trk><name>Eski İz</name><trkseg>
    <trkpt lat="40.0" lon="29.0"/>
    <trkpt lat="40.1" lon="29.1"/>
  </trkseg></trk>
</gpx>
''';

/// Namespace hiç bildirilmemiş (bazı basit üreticiler).
const _gpxNoNamespace = '''
<gpx version="1.1" creator="Basit">
  <trk><trkseg>
    <trkpt lat="39.0" lon="28.0"/>
    <trkpt lat="39.5" lon="28.5"/>
  </trkseg></trk>
</gpx>
''';

const _gpxRoute = '''
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1">
  <rte><name>Planlanan</name>
    <rtept lat="38.0" lon="27.0"/>
    <rtept lat="38.2" lon="27.2"/>
    <rtept lat="38.4" lon="27.4"/>
  </rte>
</gpx>
''';

const _gpxWaypointsOnly = '''
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1">
  <wpt lat="37.0" lon="26.0"><name>Mola</name></wpt>
  <wpt lat="37.5" lon="26.5"><name>Yakıt</name></wpt>
</gpx>
''';

const _gpxMultiSegment = '''
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1">
  <trk><trkseg>
    <trkpt lat="41.0" lon="29.0"/><trkpt lat="41.1" lon="29.1"/>
  </trkseg>
  <trkseg>
    <trkpt lat="41.2" lon="29.2"/><trkpt lat="41.3" lon="29.3"/>
  </trkseg></trk>
</gpx>
''';

void main() {
  group('parse — geçerli dosyalar', () {
    test('GPX 1.1 iz: noktalar, ad, zaman ve hız okunur', () {
      final doc = GpxParser.parse(_gpx11Track);

      expect(doc.kind, GpxSourceKind.track);
      expect(doc.points, hasLength(3));
      expect(doc.name, 'Sahil Turu'); // metadata adı önceliklidir
      expect(doc.points.first.lat, closeTo(41.01, 1e-9));
      expect(doc.points.first.lng, closeTo(29.01, 1e-9));
      expect(doc.points.first.elevationMeters, closeTo(42.5, 1e-9));
      expect(doc.points.first.speedMps, closeTo(12.5, 1e-9));
      expect(doc.startedAt, DateTime.utc(2026, 5, 1, 8));
    });

    test('GPX 1.0 farklı namespace ile de okunur', () {
      final doc = GpxParser.parse(_gpx10Track);
      expect(doc.points, hasLength(2));
      expect(doc.name, 'Eski İz'); // metadata yok → trk adına düşer
    });

    test('namespace bildirilmemiş dosya okunur', () {
      final doc = GpxParser.parse(_gpxNoNamespace);
      expect(doc.points, hasLength(2));
      expect(doc.kind, GpxSourceKind.track);
    });

    test('<rte> planlanan rota okunur', () {
      final doc = GpxParser.parse(_gpxRoute);
      expect(doc.kind, GpxSourceKind.route);
      expect(doc.points, hasLength(3));
      expect(doc.name, 'Planlanan');
    });

    test('yalnız <wpt> varsa işaret noktaları güzergâha dönüşür', () {
      final doc = GpxParser.parse(_gpxWaypointsOnly);
      expect(doc.kind, GpxSourceKind.waypointsOnly);
      expect(doc.points, hasLength(2));
      expect(doc.waypoints, hasLength(2));
      expect(doc.waypoints.first.name, 'Mola');
    });

    test('çoklu segment sırayla birleştirilir ve sayılır', () {
      final doc = GpxParser.parse(_gpxMultiSegment);
      expect(doc.points, hasLength(4));
      expect(doc.segmentCount, 2);
      expect(doc.points[1].lat, closeTo(41.1, 1e-9));
      expect(doc.points[2].lat, closeTo(41.2, 1e-9));
    });

    test('iz varken <wpt>\'ler durak olarak ayrıca korunur', () {
      const xml = '''
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1">
  <wpt lat="41.05" lon="29.05"><name>Mola</name></wpt>
  <trk><trkseg><trkpt lat="41.0" lon="29.0"/><trkpt lat="41.1" lon="29.1"/></trkseg></trk>
</gpx>''';
      final doc = GpxParser.parse(xml);
      expect(doc.kind, GpxSourceKind.track);
      expect(doc.points, hasLength(2));
      expect(doc.waypoints, hasLength(1));
    });
  });

  group('parse — hatalar', () {
    GpxErrorType typeOf(String xml) {
      try {
        GpxParser.parse(xml);
      } on GpxException catch (e) {
        return e.type;
      }
      fail('GpxException bekleniyordu');
    }

    test('boş dosya', () {
      expect(typeOf('   '), GpxErrorType.emptyFile);
    });

    test('XML olmayan içerik', () {
      expect(typeOf('bu bir gpx değil'), GpxErrorType.notXml);
    });

    test('GPX olmayan XML', () {
      expect(typeOf('<kml><Placemark/></kml>'), GpxErrorType.notGpx);
    });

    test('koordinatsız GPX', () {
      expect(
        typeOf('<gpx version="1.1"><metadata><name>x</name></metadata></gpx>'),
        GpxErrorType.noCoordinates,
      );
    });

    test('tek noktalı iz', () {
      expect(
        typeOf('<gpx version="1.1"><trk><trkseg>'
            '<trkpt lat="41.0" lon="29.0"/></trkseg></trk></gpx>'),
        GpxErrorType.tooFewPoints,
      );
    });

    test('tüm koordinatlar geçersizse invalidCoordinates', () {
      expect(
        typeOf('<gpx version="1.1"><trk><trkseg>'
            '<trkpt lat="200.0" lon="29.0"/>'
            '<trkpt lat="41.0" lon="999.0"/>'
            '</trkseg></trk></gpx>'),
        GpxErrorType.invalidCoordinates,
      );
    });
  });

  group('parse — dayanıklılık', () {
    test('tek bozuk nokta dosyayı reddetmez, atlanır', () {
      const xml = '''
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1">
  <trk><trkseg>
    <trkpt lat="41.0" lon="29.0"/>
    <trkpt lat="abc" lon="29.1"/>
    <trkpt lat="91.0" lon="29.2"/>
    <trkpt lat="41.3" lon="29.3"/>
  </trkseg></trk>
</gpx>''';
      final doc = GpxParser.parse(xml);
      expect(doc.points, hasLength(2));
      expect(doc.points.last.lat, closeTo(41.3, 1e-9));
    });

    test('bozuk <time> noktayı düşürmez, sadece null olur', () {
      const xml = '''
<gpx version="1.1"><trk><trkseg>
  <trkpt lat="41.0" lon="29.0"><time>bozuk-tarih</time></trkpt>
  <trkpt lat="41.1" lon="29.1"/>
</trkseg></trk></gpx>''';
      final doc = GpxParser.parse(xml);
      expect(doc.points, hasLength(2));
      expect(doc.points.first.time, isNull);
      expect(doc.startedAt, isNull);
    });

    test('<trkseg> olmadan doğrudan <trkpt> yazan üreticiler desteklenir', () {
      const xml = '''
<gpx version="1.1"><trk><name>Segmentsiz</name>
  <trkpt lat="41.0" lon="29.0"/>
  <trkpt lat="41.1" lon="29.1"/>
</trk></gpx>''';
      final doc = GpxParser.parse(xml);
      expect(doc.points, hasLength(2));
    });
  });
}
