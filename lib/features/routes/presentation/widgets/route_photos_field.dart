import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/features/media/data/api/media_api.dart';

/// Rota paylaşma/düzenleme formlarındaki foto alanı.
///
/// Galeriden seçilen foto anında `POST /api/Media/upload` ile yüklenir;
/// başarılı URL'ler [onChanged] ile üst forma bildirilir (form submit'te
/// `photos[]` olarak gönderilir). Yüklenemeyen foto listeden düşer.
class RoutePhotosField extends StatefulWidget {
  final List<String> initialPhotos;
  final ValueChanged<List<String>> onChanged;
  final int maxPhotos;

  const RoutePhotosField({
    super.key,
    this.initialPhotos = const [],
    required this.onChanged,
    this.maxPhotos = 5,
  });

  @override
  State<RoutePhotosField> createState() => _RoutePhotosFieldState();
}

class _RoutePhotosFieldState extends State<RoutePhotosField> {
  late final List<String> _photos = List.of(widget.initialPhotos);
  int _uploadingCount = 0;

  bool get _canAddMore =>
      _photos.length + _uploadingCount < widget.maxPhotos;

  Future<void> _pickAndUpload() async {
    if (!_canAddMore) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingCount++);
    try {
      // MediaApi deferred-features bloğunda kayıtlı — paylaşım o sayfalar hiç
      // açılmadan tetiklenebilir, kaydı garanti et.
      if (!sl.isRegistered<MediaApi>()) {
        await initDeferredFeatures();
      }
      final url = await sl<MediaApi>().uploadImage(File(picked.path));
      if (!mounted) return;
      setState(() {
        _uploadingCount--;
        _photos.add(url);
      });
      widget.onChanged(List.of(_photos));
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingCount--);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _remove(String url) {
    setState(() => _photos.remove(url));
    widget.onChanged(List.of(_photos));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(
            context,
          )!.photosCounter(_photos.length, widget.maxPhotos),
          style: AppTextStyles.bodySmall.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 72,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final url in _photos) _PhotoThumb(url: url, onRemove: () => _remove(url)),
              for (var i = 0; i < _uploadingCount; i++) const _UploadingThumb(),
              if (_canAddMore)
                InkWell(
                  onTap: _pickAndUpload,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant,
                      ),
                      color: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.4),
                    ),
                    child: Icon(
                      Icons.add_photo_alternate_outlined,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  final String url;
  final VoidCallback onRemove;
  const _PhotoThumb({required this.url, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: url.toAbsoluteImageUrl(),
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(
                width: 72,
                height: 72,
                color: colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
          Positioned(
            right: 2,
            top: 2,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadingThumb extends StatelessWidget {
  const _UploadingThumb();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: colorScheme.surfaceContainerHighest,
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
    );
  }
}
