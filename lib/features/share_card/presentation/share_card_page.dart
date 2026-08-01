import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point;
import 'package:share_plus/share_plus.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/file_name_slug.dart';
import 'package:helmove/core/utils/widget_to_image.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/features/share_card/data/share_card_file_service.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/domain/share_card_options.dart';
import 'package:helmove/features/share_card/domain/share_text.dart';
import 'package:helmove/features/share_card/presentation/widgets/route_trace_painter.dart';
import 'package:helmove/features/share_card/presentation/widgets/share_card_canvas.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Paylaşım kartı önizleme + paylaşma/kaydetme ekranı.
///
/// Ekranda görünen önizleme ile çıktı **aynı widget'tır** (gerçek boyutta
/// layout edilip `FittedBox` ile küçültülür), böylece "önizlemede farklı,
/// çıktıda farklı" sınıfı hatalar oluşamaz.
class ShareCardPage extends StatefulWidget {
  /// Kart verisini tembel yükler — feed'den gelen rota entity'sinde `polyline`
  /// olmadığı için çağıran taraf burada detay isteği yapabilir
  /// (`gpx_export_action` ile aynı desen). `null` → "rota verisi yok".
  final Future<ShareCardData?> Function() load;

  /// Dosya adının gövdesi (rota/sürüş başlığı) — ASCII'ye indirgenir.
  final String fileBaseName;

  const ShareCardPage({
    super.key,
    required this.load,
    required this.fileBaseName,
  });

  /// Sayfanın route'u — sheet kapatıp açan çağrılar (ride özeti) `NavigatorState`
  /// üzerinden doğrudan bunu push eder.
  static Route<void> route({
    required Future<ShareCardData?> Function() load,
    required String fileBaseName,
  }) {
    return MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ShareCardPage(load: load, fileBaseName: fileBaseName),
    );
  }

  /// Kartı kök navigator'da tam ekran açar (bottom bar'ın üstünde).
  static Future<void> open(
    BuildContext context, {
    required Future<ShareCardData?> Function() load,
    required String fileBaseName,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      route(load: load, fileBaseName: fileBaseName),
    );
  }

  @override
  State<ShareCardPage> createState() => _ShareCardPageState();
}

class _ShareCardPageState extends State<ShareCardPage> {
  static const _service = ShareCardFileService();

  final GlobalKey _cardKey = GlobalKey();

  ShareCardData? _data;
  List<Point> _trace = const [];
  ImageProvider? _photo;

  ShareCardStyle _style = ShareCardStyle.transparent;
  ShareCardFormat _format = ShareCardFormat.story;

  bool _loading = true;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // precacheImage inherited widget okur → ilk frame'den sonra çalıştırılmalı.
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    ShareCardData? data;
    try {
      data = await widget.load();
    } catch (_) {
      data = null;
    }
    if (!mounted) return;

    if (data == null) {
      setState(() {
        _loading = false;
        _failed = true;
      });
      return;
    }

    // Sadeleştirme bir kez: her rebuild'de 10 bin nokta işlemek anlamsız.
    final trace = prepareTrace(data.trace);
    final photo = await _precache(data.initialPhotoUrl);
    if (!mounted) return;

    setState(() {
      _data = data;
      _trace = trace;
      _photo = photo;
      _loading = false;
    });
  }

  /// Görseli capture'dan ÖNCE yükler — yüklenmemiş görsel kartta boş çıkar.
  Future<ImageProvider?> _precache(String? url) async {
    if (url == null || url.isEmpty) return null;
    final provider = NetworkImage(url);
    try {
      await precacheImage(provider, context);
    } catch (_) {
      return null; // görsel yüklenemedi → kart marka zeminine düşer
    }
    return provider;
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2160,
      imageQuality: 92,
    );
    if (picked == null || !mounted) return;

    final provider = FileImage(File(picked.path));
    try {
      await precacheImage(provider, context);
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context)!.shareCardRenderFailed);
      return;
    }
    if (!mounted) return;
    setState(() {
      _photo = provider;
      _style = ShareCardStyle.photo;
    });
  }

  Future<void> _selectStyle(ShareCardStyle style) async {
    if (style == ShareCardStyle.photo && _photo == null) {
      await _pickPhoto();
      return;
    }
    setState(() => _style = style);
  }

  /// Kartı byte'a çevirir. Şeffaf sticker'da PNG olarak KALIR (JPEG alfa
  /// kanalını atar, şeffaf alanlar siyaha döner).
  Future<Uint8List?> _renderPng() async {
    // Chip değişikliği hemen öncesinde olabilir; kart boyanmış olsun.
    await WidgetsBinding.instance.endOfFrame;
    return captureBoundaryPng(_cardKey);
  }

  Future<void> _shareImage() async {
    final data = _data;
    if (data == null || _busy) return;

    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);

    try {
      final png = await _renderPng();
      if (png == null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.shareCardRenderFailed)),
        );
        return;
      }

      final file = await _service.writeTempCard(
        png,
        baseName: widget.fileBaseName,
        width: _format.width.round(),
        height: _format.height.round(),
        keepTransparency: _style.isTransparent,
      );
      await SharePlus.instance.share(
        ShareParams(files: [file], text: shareTextFromCardData(data, l10n)),
      );
      unawaited(_service.cleanupOldCards());
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.shareCardRenderFailed)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Galeriye kaydeder. Şeffaf sticker akışının asıl yolu bu: kullanıcı
  /// Instagram'da story'sini kurar, sonra "sticker → galeriden görsel" ile
  /// PNG'yi üstüne koyar (sistem paylaşım sayfası şeffaflığı korumaz, görseli
  /// tam ekran arka plan olarak açar).
  Future<void> _saveToGallery() async {
    if (_data == null || _busy) return;

    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);

    try {
      final png = await _renderPng();
      if (png == null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.shareCardRenderFailed)),
        );
        return;
      }
      await Gal.putImageBytes(
        png,
        name: '${slugifyFileName(widget.fileBaseName)}_${fileNameTimestamp()}',
      );
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.shareCardSavedToGallery)),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.shareCardSaveFailed)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareTextOnly() async {
    final data = _data;
    if (data == null) return;
    final l10n = AppLocalizations.of(context)!;
    await SharePlus.instance.share(
      ShareParams(text: shareTextFromCardData(data, l10n)),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.shareCardTitle),
        ),
        body: SafeArea(top: false, child: _buildBody(l10n)),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final data = _data;
    if (_failed || data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.route_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.shareCardNoRouteData,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Center(child: _preview(data)),
          ),
        ),
        _controls(l10n),
      ],
    );
  }

  /// Önizleme: köşe yuvarlaması/gölge ve şeffaflık daması `RepaintBoundary`'nin
  /// DIŞINDA — capture yalnızca kartın kendi katmanını alır, süslemeler çıktıya
  /// karışmaz.
  Widget _preview(ShareCardData data) {
    final card = FittedBox(
      fit: BoxFit.contain,
      child: RepaintBoundary(
        key: _cardKey,
        child: ShareCardCanvas(
          data: data,
          trace: _trace,
          style: _style,
          format: _format,
          photo: _photo,
        ),
      ),
    );

    if (_style.isTransparent) {
      // Dama deseni: kullanıcı arka planın gerçekten şeffaf olduğunu görsün.
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: CustomPaint(
          painter: _CheckerboardPainter(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          child: card,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: card,
      ),
    );
  }

  Widget _controls(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap: dar ekranlarda çipler tek satıra sığmaz, alt satıra iner.
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                label: l10n.shareCardStyleTransparent,
                icon: Icons.layers_clear_rounded,
                selected: _style.isTransparent,
                onTap: () => _selectStyle(ShareCardStyle.transparent),
              ),
              _chip(
                label: l10n.shareCardStyleBrand,
                icon: Icons.auto_awesome_rounded,
                selected: _style == ShareCardStyle.brand,
                onTap: () => _selectStyle(ShareCardStyle.brand),
              ),
              _chip(
                label: l10n.shareCardStylePhoto,
                icon: Icons.photo_outlined,
                selected: _style == ShareCardStyle.photo && _photo != null,
                onTap: () => _selectStyle(ShareCardStyle.photo),
              ),
              // Oran seçimi yalnız zeminli kartta anlamlı.
              if (_style.supportsFormat) ...[
                _chip(
                  label: l10n.shareCardFormatStory,
                  icon: Icons.crop_portrait_rounded,
                  selected: _format == ShareCardFormat.story,
                  onTap: () => setState(() => _format = ShareCardFormat.story),
                ),
                _chip(
                  label: l10n.shareCardFormatPost,
                  icon: Icons.crop_square_rounded,
                  selected: _format == ShareCardFormat.post,
                  onTap: () => setState(() => _format = ShareCardFormat.post),
                ),
              ],
            ],
          ),
          if (_style.isTransparent)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
              child: Text(
                l10n.shareCardTransparentHint,
                textAlign: TextAlign.center,
                style: AppTextStyles.medium.copyWith(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else if (_photo != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: Text(l10n.shareCardChangePhoto),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    _photo = null;
                    _style = ShareCardStyle.brand;
                  }),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(l10n.shareCardRemovePhoto),
                ),
              ],
            )
          else
            const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _saveToGallery,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.download_rounded),
                  label: Text(l10n.shareCardSaveToGallery),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _shareImage,
                  icon: const Icon(Icons.ios_share_rounded),
                  label: Text(l10n.share),
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: _busy ? null : _shareTextOnly,
            child: Text(
              l10n.shareCardShareTextOnly,
              style: AppTextStyles.medium.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.14)
          : colorScheme.onSurface.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.6)
                  : colorScheme.onSurface.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.primary : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.bold.copyWith(
                  fontSize: 13,
                  color: selected
                      ? AppColors.primary
                      : colorScheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Şeffaflığı gösteren dama deseni (yalnız önizleme süsü, çıktıya girmez).
class _CheckerboardPainter extends CustomPainter {
  final Color color;
  const _CheckerboardPainter({required this.color});

  static const _cell = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = color.withValues(alpha: 0.05);
    final dark = Paint()..color = color.withValues(alpha: 0.10);
    canvas.drawRect(Offset.zero & size, light);

    for (var y = 0.0; y < size.height; y += _cell) {
      for (var x = 0.0; x < size.width; x += _cell) {
        final odd = ((x / _cell).floor() + (y / _cell).floor()) % 2 == 1;
        if (odd) canvas.drawRect(Rect.fromLTWH(x, y, _cell, _cell), dark);
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerboardPainter oldDelegate) =>
      oldDelegate.color != color;
}
