import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/gpx_file_service.dart';
import 'gpx_gate.dart';
import 'package:helmove/l10n/app_localizations.dart';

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
  // await'lerden önce yakalanır; sonrasında context'ten okunamaz.
  final l10n = AppLocalizations.of(context)!;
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
      SnackBar(content: Text(l10n.gpxRouteDataUnavailable)),
    );
    return;
  }
  if (xml == null || xml.isEmpty) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.gpxNothingToExport)),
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
      SnackBar(content: Text(l10n.gpxFileCreateFailed)),
    );
  }
}
