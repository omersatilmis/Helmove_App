import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/entities/gpx_document.dart';
import '../domain/gpx_exception.dart';
import '../domain/gpx_import_policy.dart';
import 'gpx_parser.dart';

/// Dosya seçme/yazma katmanı — I/O burada toplanır, parser/writer saf kalır.
class GpxFileService {
  const GpxFileService();

  static const _exportDirName = 'gpx_export';

  /// Kullanıcıya dosya seçtirir ve parse eder.
  ///
  /// `null` = kullanıcı iptal etti (hata değil, sessizce çıkılmalı).
  /// Okunamayan dosyalarda [GpxException] fırlatır.
  Future<GpxDocument?> pickAndParse() async {
    // FileType.custom + allowedExtensions:['gpx'] iOS'ta ÇALIŞMAZ: GPX bir
    // sistem UTI'si değil, picker tüm dosyaları soluk gösterir ve seçtirmez.
    // Bu yüzden her şeyi açıp uzantıyı kendimiz doğruluyoruz.
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
      withData: false,
    );

    final path = result?.files.single.path;
    if (path == null) return null; // iptal

    final file = File(path);
    if (!await file.exists()) {
      throw const GpxException(GpxErrorType.emptyFile);
    }

    final length = await file.length();
    if (length == 0) {
      throw const GpxException(GpxErrorType.emptyFile);
    }
    if (length > GpxImportPolicy.maxFileBytes) {
      throw const GpxException(GpxErrorType.tooLarge);
    }

    final content = await file.readAsString();
    // Büyük izlerde XML parse main thread'i saniyelerce bloklar.
    return compute(_parseInIsolate, content);
  }

  /// GPX içeriğini geçici dosyaya yazar ve paylaşıma hazır [XFile] döner.
  Future<XFile> writeTempGpx(String xml, String baseName) async {
    final directory = Directory(
      '${(await getTemporaryDirectory()).path}/$_exportDirName',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final fileName = '${_slugify(baseName)}_${_timestamp()}.gpx';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(xml);

    return XFile(file.path, mimeType: 'application/gpx+xml', name: fileName);
  }

  /// 24 saatten eski export dosyalarını siler (geçici dizin şişmesin).
  Future<void> cleanupOldExports() async {
    try {
      final directory = Directory(
        '${(await getTemporaryDirectory()).path}/$_exportDirName',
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
      debugPrint('[gpx] eski export temizliği başarısız: $e');
    }
  }

  /// Dosya adını ASCII'ye indirger — Android SAF ve iOS AirDrop bozuk/Türkçe
  /// karakterli isimlerde takılabiliyor.
  static String _slugify(String raw) {
    const turkish = {
      'ç': 'c', 'Ç': 'C', 'ğ': 'g', 'Ğ': 'G', 'ı': 'i', 'İ': 'I',
      'ö': 'o', 'Ö': 'O', 'ş': 's', 'Ş': 'S', 'ü': 'u', 'Ü': 'U',
    };
    var text = raw.trim();
    turkish.forEach((from, to) => text = text.replaceAll(from, to));
    text = text.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    text = text.replaceAll(RegExp(r'_+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    if (text.isEmpty) text = 'rota';
    return 'helmove_${text.length > 40 ? text.substring(0, 40) : text}';
  }

  static String _timestamp() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}'
        '_${two(now.hour)}${two(now.minute)}';
  }
}

/// `compute` isolate'inde çalışır — üst seviye fonksiyon olmalı.
GpxDocument _parseInIsolate(String xml) => GpxParser.parse(xml);
