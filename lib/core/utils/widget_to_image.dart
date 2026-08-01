import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Ekrandaki bir [RepaintBoundary]'yi PNG byte'larına çevirir.
///
/// Kullanım kuralları (paylaşım kartı bunlara dayanıyor):
/// - [key] doğrudan `RepaintBoundary`'ye verilmeli; boundary bir `FittedBox`
///   ile küçültülüyorsa **transform'un altında** kalmalı. O zaman çıktı
///   child'ın kendi logical boyutunda gelir (örn. 1080x1920), ekranda kapladığı
///   küçük alandan bağımsız.
/// - `Offstage` ile sarılmış ağaç boyanmaz → capture boş döner. Görünmeyen ama
///   boyanan bir yerleşim (ör. `ClipRect` içinde ekran dışına taşan) gerekir.
/// - Ağdan gelen görseller (avatar/fotoğraf) capture'dan ÖNCE
///   `precacheImage` ile yüklenmeli; yoksa boş alan olarak çıkar.
///
/// Başarısızlıkta `null` döner (istisna fırlatmaz) — çağıran taraf kullanıcıya
/// "görsel oluşturulamadı" mesajı gösterir.
Future<Uint8List?> captureBoundaryPng(
  GlobalKey key, {
  double pixelRatio = 1.0,
}) async {
  // İlk denemede boundary henüz boyanmamış olabilir; bir frame bekleyip
  // yeniden denemek pratikte yeterli (debugNeedsPaint release'de kullanılamaz).
  for (var attempt = 0; attempt < 2; attempt++) {
    if (attempt > 0) await WidgetsBinding.instance.endOfFrame;

    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) continue;

    ui.Image? image;
    try {
      image = await renderObject.toImage(pixelRatio: pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = data?.buffer.asUint8List();
      if (bytes != null && bytes.isNotEmpty) return bytes;
    } catch (e) {
      debugPrint('[share_card] capture başarısız (deneme ${attempt + 1}): $e');
    } finally {
      // 1080x1920 raw ~8 MB; dispose edilmezse üst üste üretimde birikir.
      image?.dispose();
    }
  }
  return null;
}
