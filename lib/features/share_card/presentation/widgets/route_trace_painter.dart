import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
// mapbox_maps_flutter kendi Size/ImageSource sınıflarını da ihraç ediyor →
// yalnızca geometri tiplerini alıyoruz (Flutter'ın Size'ı gölgelenmesin).
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point;

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/utils/route_geometry.dart';

/// Paylaşım kartındaki rota izi — harita YOK, izi kendimiz çiziyoruz.
///
/// Gerekçe: sürüş biter bitmez backend'den harita görseli gelmiyor
/// (`/api/rides` DTO'sunda `routeImageUrl` henüz yok) ve marka renginde bir iz
/// generic harita görüntüsünden çok daha iyi duruyor.
///
/// Projeksiyon: equirectangular + `cos(centerLat)` düzeltmesi. Bu düzeltme
/// olmadan rota Türkiye enlemlerinde yatayda ~%25 sıkışır (daireler elips
/// görünür). Mercator ile fark, tek bir sürüşün kapladığı alanda gözle ayırt
/// edilemez; proje de aynı yaklaşımı kullanıyor (`RouteGeometry`).
class RouteTracePainter extends CustomPainter {
  /// [prepareTrace] ile sadeleştirilmiş nokta listesi.
  final List<Point> points;

  /// Ana izin kalınlığı (kart formatına göre 12-14).
  final double strokeWidth;

  /// Şeffaf sticker veya fotoğraf zemini: iz bilinmeyen bir görüntünün üstüne
  /// düşer → okunurluk için koyu kontur eklenir, marka halosu çizilmez
  /// (şeffaf PNG'de leke, fotoğrafın üstünde kir gibi durur).
  final bool needsContrast;

  const RouteTracePainter({
    required this.points,
    required this.strokeWidth,
    this.needsContrast = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.isEmpty) return;

    final box = RouteGeometry.bounds(points);
    if (box == null) return;

    // Marker'lar ve glow taşmasın diye kenar boşluğu.
    final padding = math.max(strokeWidth * 2.2, size.shortestSide * 0.05);
    final availableWidth = size.width - padding * 2;
    final availableHeight = size.height - padding * 2;
    if (availableWidth <= 0 || availableHeight <= 0) return;

    final centerLat = (box.minLat + box.maxLat) / 2;
    // Kutuplara yakın dejenere değerlere karşı alt sınır.
    final lngScale = math.max(0.1, math.cos(centerLat * math.pi / 180));

    final spanX = (box.maxLng - box.minLng) * lngScale;
    final spanY = box.maxLat - box.minLat;

    // Tek noktada duran sürüş / sıfır alan: ortada tek işaret.
    if (spanX < 1e-9 && spanY < 1e-9) {
      _drawEndpoint(canvas, size.center(Offset.zero), isStart: false);
      return;
    }

    // Sıfıra bölmeyi engelle (tam kuzey-güney veya tam doğu-batı rota).
    final scaleX = spanX < 1e-9 ? double.infinity : availableWidth / spanX;
    final scaleY = spanY < 1e-9 ? double.infinity : availableHeight / spanY;
    final scale = math.min(scaleX, scaleY);

    final drawnWidth = spanX * scale;
    final drawnHeight = spanY * scale;
    final originX = (size.width - drawnWidth) / 2;
    final originY = (size.height - drawnHeight) / 2;

    Offset toOffset(Point p) {
      final lat = p.coordinates.lat.toDouble();
      final lng = p.coordinates.lng.toDouble();
      return Offset(
        originX + (lng - box.minLng) * lngScale * scale,
        // Ekran y'si aşağı doğru büyür, enlem yukarı → ters çeviriyoruz.
        originY + (box.maxLat - lat) * scale,
      );
    }

    final path = Path();
    final first = toOffset(points.first);
    path.moveTo(first.dx, first.dy);
    Offset last = first;
    for (var i = 1; i < points.length; i++) {
      last = toOffset(points[i]);
      path.lineTo(last.dx, last.dy);
    }

    final bounds = path.getBounds();

    // 0) Halo — iz bir ışık kaynağı gibi çevresini aydınlatır; yoksa kartın
    // geniş boşluğu ölü siyah kalıyor. Fotoğraf zemininde çizilmez.
    if (!needsContrast) {
      final center = bounds.center;
      final radius = math.max(bounds.longestSide * 0.8, size.shortestSide * 0.6);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(center, radius, [
            AppColors.primary.withValues(alpha: 0.13),
            // Alpha 0 aynı hue ile: Colors.transparent siyaha kayma riski taşır.
            AppColors.primary.withValues(alpha: 0.0),
          ]),
      );
    }

    // 1) Glow — izin altında yumuşak turuncu hale. Şeffaf/fotoğraf zemininde
    // ÇİZİLMEZ: açık bir fotoğrafın üstünde kirli gri bir leke bırakıyor.
    if (!needsContrast) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.primary.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    // 2) Koyu kontur + yumuşak gölge — bilinmeyen zeminde izi ayırır.
    if (needsContrast) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 10
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.black.withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.black.withValues(alpha: 0.45),
      );
    }

    // 3) Ana iz — açık turuncudan markaya doğru gradient.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = ui.Gradient.linear(
          bounds.topLeft,
          bounds.bottomRight,
          const [AppColors.primaryLight, AppColors.primary],
        ),
    );

    _drawEndpoint(canvas, first, isStart: true);
    _drawEndpoint(canvas, last, isStart: false);
  }

  /// Başlangıç: beyaz dolgu + turuncu kenar. Bitiş: turuncu dolgu + beyaz
  /// kenar + iç nokta. İkon/glyph kullanılmıyor — font bağımlılığı olmasın.
  void _drawEndpoint(Canvas canvas, Offset center, {required bool isStart}) {
    final radius = isStart ? strokeWidth * 0.95 : strokeWidth * 1.15;

    canvas.drawCircle(
      center,
      radius + strokeWidth * 0.5,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = isStart ? Colors.white : AppColors.primary,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.36
        ..color = isStart ? AppColors.primary : Colors.white,
    );

    if (!isStart) {
      canvas.drawCircle(
        center,
        radius * 0.34,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(RouteTracePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.needsContrast != needsContrast;
}

/// İzi çizime hazırlar: çok yoğun listeleri Douglas–Peucker ile seyreltir.
///
/// 1080px genişlikte 800 nokta zaten alt-piksel yoğunluğu; 3 saatlik bir
/// sürüşün ~10.000 noktası burada erir ve `Path` tek frame'de çizilir.
/// **Bir kez** hesaplanıp saklanmalı (her repaint'te değil).
List<Point> prepareTrace(List<Point> raw, {int maxPoints = 800}) {
  if (raw.length <= maxPoints) return raw;

  // Douglas–Peucker en kötü durumda O(n²) ve sublist kopyalar üretir; saatlerce
  // süren bir sürüşün 10 bin noktasını doğrudan vermek main thread'i takabilir.
  // Önce kaba örnekleme, sonra şekli koruyan sadeleştirme.
  final input = raw.length > 3000 ? _sampleEvenly(raw, 3000) : raw;

  var epsilon = 5.0; // metre
  var simplified = input;
  for (var i = 0; i < 8 && simplified.length > maxPoints; i++) {
    simplified = RouteGeometry.simplify(input, epsilon);
    epsilon *= 2;
  }

  // Hâlâ yoğunsa (aynı noktada bekleyen GPS kaydı gibi) sabit adımla kes.
  return simplified.length > maxPoints
      ? _sampleEvenly(simplified, maxPoints)
      : simplified;
}

/// Baş ve sonu koruyarak eşit aralıklı örnekleme.
List<Point> _sampleEvenly(List<Point> points, int target) {
  final step = (points.length / target).ceil();
  final sampled = <Point>[];
  for (var i = 0; i < points.length; i += step) {
    sampled.add(points[i]);
  }
  if (!identical(sampled.last, points.last)) sampled.add(points.last);
  return sampled;
}
