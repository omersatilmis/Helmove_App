import 'package:flutter/material.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/text_styles.dart';

import '../../domain/usecases/create_post_usecase.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Grup sürüşünü anasayfa feed'inde post olarak paylaşma sheet'i —
/// tur detayındaki paylaş butonundan açılır. Opsiyonel mesaj + AppLocalizations.of(context)!.share.
/// Başarıda `true` ile kapanır (çağıran snackbar gösterir).
class ShareRideToFeedSheet {
  static Future<bool?> show(
    BuildContext context, {
    required int rideId,
    required String rideTitle,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Branch Navigator'da açılırsa alt navigasyon barının arkasında kalır.
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) =>
          _ShareRideToFeedBody(rideId: rideId, rideTitle: rideTitle),
    );
  }
}

class _ShareRideToFeedBody extends StatefulWidget {
  final int rideId;
  final String rideTitle;

  const _ShareRideToFeedBody({required this.rideId, required this.rideTitle});

  @override
  State<_ShareRideToFeedBody> createState() => _ShareRideToFeedBodyState();
}

class _ShareRideToFeedBodyState extends State<_ShareRideToFeedBody> {
  final _controller = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final result = await sl<CreatePostUseCase>()(
      CreatePostParams(
        type: 0, // Post
        text: _controller.text.trim(),
        visibility: 0, // Public
        groupRideId: widget.rideId,
      ),
    );
    if (!mounted) return;

    result.fold(
      (failure) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      },
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        padding: EdgeInsets.fromLTRB(24, 14, 24, media.viewPadding.bottom + 20),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              AppLocalizations.of(context)!.shareOnFeed,
              style: AppTextStyles.h3.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(
                context,
              )!.shareRideOnFeedDescription(widget.rideTitle),
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context)!.writeSomethingOptional,
                counterText: '',
                filled: true,
                fillColor: colorScheme.onSurface.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(_submitting ? AppLocalizations.of(context)!.sharing : AppLocalizations.of(context)!.share),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
