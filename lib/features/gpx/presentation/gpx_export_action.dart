import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/gpx_file_service.dart';
import 'gpx_gate.dart';

/// GPX dışa aktarmanın dört giriş noktası (geçmiş sürüş kartı/detayı,
/// planlanan rota, paylaşılan rota) için ortak akış:
/// Plus kontrolü → içerik üretimi → geçici dosya → sistem paylaşım sayfası.
///
/// [buildXml] tembeldir: sürüş noktaları yalnız detay ucundan geldiği için
/// ağ çağrısı burada yapılır ve yükleniyor göstergesi bu sürede görünür.
/// `null` dönerse "veri yok" sayılır (örn. polyline'sız paylaşılan rota).
Future<void> exportGpx(
  BuildContext context, {
  required Future<String?> Function() buildXml,
  required String fileBaseName,
}) async {
  if (!await ensureGpxAccess(context)) return;
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  const service = GpxFileService();

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );

  String? xml;
  Object? error;
  try {
    xml = await buildXml();
  } catch (e) {
    error = e;
  }

  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop(); // yükleniyor dialogu

  if (error != null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Rota verileri alınamadı.')),
    );
    return;
  }
  if (xml == null || xml.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Bu rotanın dışa aktarılacak verisi yok.')),
    );
    return;
  }

  try {
    final file = await service.writeTempGpx(xml, fileBaseName);
    await SharePlus.instance.share(ShareParams(files: [file]));
    // Paylaşım bittikten sonra: eski dosyaları temizle (bloklamadan).
    unawaited(service.cleanupOldExports());
  } catch (e) {
    messenger.showSnackBar(
      const SnackBar(content: Text('GPX dosyası oluşturulamadı.')),
    );
  }
}
