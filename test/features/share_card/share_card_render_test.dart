import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show Point, Position;

import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/domain/share_card_options.dart';
import 'package:helmove/features/share_card/presentation/widgets/route_trace_painter.dart';
import 'package:helmove/features/share_card/presentation/widgets/share_card_canvas.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Paylaşım kartını gerçek çıktı boyutunda render eder.
///
/// Amaç iki yönlü: (1) sabit yükseklikli kartta taşma/hata olmadığını
/// doğrulamak, (2) `SHARE_CARD_OUT` verildiğinde PNG'leri diske yazıp tasarımı
/// gözle kontrol edebilmek:
///
/// ```
/// SHARE_CARD_OUT=/tmp/cards flutter test test/features/share_card
/// ```
void main() {
  setUpAll(() async {
    // Testlerde varsayılan font kutu çizer; gerçek tipografiyi görmek için
    // Urbanist'i elle yüklüyoruz.
    final loader = FontLoader('Urbanist');
    for (final file in const [
      'assets/fonts/Urbanist-Bold.ttf',
      'assets/fonts/Urbanist-Medium.ttf',
      'assets/fonts/Urbanist-Regular.ttf',
    ]) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
  });

  for (final format in ShareCardFormat.values) {
    testWidgets('kart ${format.name} formatında taşmadan render olur', (
      tester,
    ) async {
      await _pumpAndCapture(
        tester,
        data: _sampleData(),
        format: format,
        fileName: 'card_${format.name}.png',
      );
    });
  }

  testWidgets('izsiz sürüşte filigrana düşer', (tester) async {
    await _pumpAndCapture(
      tester,
      data: _sampleData(trace: const [], avgSpeed: null, maxSpeed: null),
      format: ShareCardFormat.story,
      fileName: 'card_no_trace.png',
    );
  });

  testWidgets('fotoğraf varyantı overlay ile render olur', (tester) async {
    // Gerçek bir fotoğraf yerine sentetik görsel: overlay/kontrast ve izin
    // fotoğraf üstünde okunurluğunu doğrulamak için yeterli.
    late final ImageProvider photo;
    await tester.runAsync(() async {
      photo = MemoryImage(await _syntheticPhotoBytes());
    });
    await _pumpAndCapture(
      tester,
      data: _sampleData(),
      format: ShareCardFormat.story,
      fileName: 'card_photo.png',
      style: ShareCardStyle.photo,
      photo: photo,
    );
  });

  testWidgets('küçük ekranda FittedBox içinde bile tam çözünürlük korunur', (
    tester,
  ) async {
    // WYSIWYG'in dayandığı varsayım: RepaintBoundary transform'un ALTINDA
    // kaldığı için kendi logical boyutunda (1080x1920) render olur — ekranda
    // küçücük görünse bile capture tam çözünürlüklü çıkar.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    final data = _sampleData();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(
          child: Center(
            child: FittedBox(
              child: RepaintBoundary(
                key: key,
                child: ShareCardCanvas(
                  data: data,
                  trace: prepareTrace(data.trace),
                  style: ShareCardStyle.brand,
                  format: ShareCardFormat.story,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    expect(boundary.size, const Size(1080, 1920));
  });

  testWidgets('şeffaf sticker: arka plan gerçekten boş ve içeriğe kırpılı', (
    tester,
  ) async {
    final size = await _pumpAndCapture(
      tester,
      data: _sampleData(),
      format: ShareCardFormat.story,
      fileName: 'card_sticker.png',
      style: ShareCardStyle.transparent,
      // Şeffaf tuval içeriğe kırpıldığı için view'i bol tutuyoruz.
      viewSize: const Size(1080, 2400),
    );

    // Genişlik sabit 1080, yükseklik içeriğe göre (tam boy 1920 DEĞİL).
    expect(size.width, 1080);
    expect(size.height, lessThan(1600));
  });
}

Future<Size> _pumpAndCapture(
  WidgetTester tester, {
  required ShareCardData data,
  required ShareCardFormat format,
  required String fileName,
  ShareCardStyle style = ShareCardStyle.brand,
  ImageProvider? photo,
  Size? viewSize,
}) async {
  tester.view.physicalSize = viewSize ?? Size(format.width, format.height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Material şart: Material ağacı olmadan Text'ler debug modda sarı
      // alt çizgiyle çizilir (gerçek akışta kart Scaffold içinde).
      home: Material(
        color: Colors.transparent,
        // Gerçek akışla aynı: kart FittedBox içinde, yani sınırsız constraint
        // alır — şeffaf sticker içeriğine göre kırpılabilir.
        child: Center(
          child: FittedBox(
            child: RepaintBoundary(
              key: key,
              child: ShareCardCanvas(
                data: data,
                trace: prepareTrace(data.trace),
                style: style,
                format: format,
                photo: photo,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // pumpAndSettle KULLANILMAZ: asset PNG decode'u fake-async kuyruğunda
  // tamamlanmadığı için 10 dakikalık varsayılan timeout'a kadar bekler.
  // Logo'yu gerçek async kuyrukta yükleyip tek frame pump etmek yeterli.
  await tester.runAsync(() async {
    await precacheImage(
      const AssetImage('assets/images/app_logo.png'),
      key.currentContext!,
    );
    if (photo != null) await precacheImage(photo, key.currentContext!);
  });
  await tester.pump();

  // Taşma/çizim hatası varsa burada exception birikmiş olur.
  expect(tester.takeException(), isNull);

  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  if (style != ShareCardStyle.transparent) {
    expect(boundary.size, Size(format.width, format.height));
  }

  // Şeffaf sticker'ın alfa kanalı gerçekten boş mu? (zemin çizilmemeli)
  if (style == ShareCardStyle.transparent) {
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      final bytes = raw!.buffer.asUint8List();
      expect(bytes[3], 0, reason: 'sol üst köşe şeffaf olmalı');
      expect(bytes[bytes.length - 1], 0, reason: 'sağ alt köşe şeffaf olmalı');
    });
  }

  final outDir = Platform.environment['SHARE_CARD_OUT'];
  if (outDir == null) return boundary.size;

  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final directory = Directory(outDir);
    if (!directory.existsSync()) directory.createSync(recursive: true);
    File(
      '${directory.path}/$fileName',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  return boundary.size;
}

/// Ankara çevresinde dolambaçlı örnek bir iz.
List<Point> _sampleTrace() {
  final points = <Point>[];
  for (var i = 0; i < 220; i++) {
    final t = i / 219;
    final lat = 39.93 + 0.42 * t + 0.05 * math.sin(t * math.pi * 5);
    final lng = 32.85 - 0.55 * t + 0.09 * math.cos(t * math.pi * 4);
    points.add(Point(coordinates: Position(lng, lat)));
  }
  return points;
}

ShareCardData _sampleData({
  String title = 'Ankara → Çamlıdere',
  String routeLabel = 'Ankara → Çamlıdere',
  List<Point>? trace,
  double? avgSpeed = 68.4,
  double? maxSpeed = 124.7,
}) {
  return ShareCardData(
    title: title,
    routeLabel: routeLabel,
    distanceKm: 142.3,
    durationSeconds: 8100,
    avgSpeedKmh: avgSpeed,
    maxSpeedKmh: maxSpeed,
    trace: trace ?? _sampleTrace(),
  );
}

/// Fotoğraf yerine kullanılan sentetik görsel (gradient + şeritler).
Future<Uint8List> _syntheticPhotoBytes() async {
  final recorder = ui.PictureRecorder();
  const size = Size(720, 1280);
  final canvas = Canvas(recorder, Offset.zero & size);
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        [const Color(0xFF3C6E9F), const Color(0xFF9F6B3C)],
      ),
  );
  for (var y = 0.0; y < size.height; y += 120) {
    canvas.drawRect(
      Rect.fromLTWH(0, y, size.width, 40),
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
  }
  final image = await recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}
