import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
// XFile'ı cross_file'dan alıyoruz (bu paket de ihraç ediyor, çakışmasın).
import 'package:flutter_image_compress/flutter_image_compress.dart' hide XFile;
import 'package:path_provider/path_provider.dart';

import 'package:helmove/core/utils/file_name_slug.dart';

/// Kart görselini geçici dosyaya yazar (paylaşıma hazır [XFile]).
///
/// `GpxFileService` ile aynı desen: `<temp>/share_card` alt dizini + 24 saatlik
/// temizlik. Paylaşımdan sonra dosyayı silmiyoruz — sistem paylaşım sayfası
/// dosyayı asenkron okuyabilir.
class ShareCardFileService {
  const ShareCardFileService();

  static const _dirName = 'share_card';

  /// Kart görselini diske yazar.
  ///
  /// [keepTransparency] true ise **PNG olarak kalır** — şeffaf sticker'ın alfa
  /// kanalı JPEG'de kaybolur (şeffaf alanlar siyaha döner). Zeminli kartta ise
  /// JPEG'e sıkıştırılır: gradient + blur PNG'de 2-3 MB'a çıkıyor, q=92 JPEG
  /// ~0.5 MB ve Instagram görseli zaten yeniden sıkıştırıyor.
  ///
  /// [width]/[height] kartın gerçek boyutu — sıkıştırıcıya verilmezse kendi
  /// varsayılan sınırlarıyla görseli yeniden ölçekler.
  Future<XFile> writeTempCard(
    Uint8List pngBytes, {
    required String baseName,
    required int width,
    required int height,
    bool keepTransparency = false,
  }) async {
    final directory = Directory(
      '${(await getTemporaryDirectory()).path}/$_dirName',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    Uint8List bytes = pngBytes;
    var extension = 'png';
    var mimeType = 'image/png';
    if (!keepTransparency) {
      try {
        final jpeg = await FlutterImageCompress.compressWithList(
          pngBytes,
          quality: 92,
          minWidth: width,
          minHeight: height,
          format: CompressFormat.jpeg,
        );
        if (jpeg.isNotEmpty) {
          bytes = jpeg;
          extension = 'jpg';
          mimeType = 'image/jpeg';
        }
      } catch (e) {
        // Sıkıştırma başarısızsa PNG olarak paylaşmak hâlâ doğru sonuç verir.
        debugPrint(
          '[share_card] JPEG sıkıştırma başarısız, PNG kullanılıyor: $e',
        );
      }
    }

    final fileName =
        '${slugifyFileName(baseName)}_${fileNameTimestamp()}.$extension';
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    return XFile(file.path, mimeType: mimeType, name: fileName);
  }

  /// 24 saatten eski kart dosyalarını siler (geçici dizin şişmesin).
  Future<void> cleanupOldCards() async {
    try {
      final directory = Directory(
        '${(await getTemporaryDirectory()).path}/$_dirName',
      );
      if (!await directory.exists()) return;

      final cutoff = DateTime.now().subtract(const Duration(hours: 24));
      await for (final entity in directory.list()) {
        if (entity is! File) continue;
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) {
          await entity.delete();
        }
      }
    } catch (e) {
      debugPrint('[share_card] eski kart temizliği başarısız: $e');
    }
  }
}
