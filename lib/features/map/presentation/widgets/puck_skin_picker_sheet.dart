import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:helmove/core/theme/app_colors.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../domain/entities/puck_skin.dart';
import '../../domain/repositories/puck_skin_repository.dart';

/// Haritadaki motor görselini seçtiren sheet.
///
/// Katalog backend'den gelir. Aynı motorun renk varyantları tek kartta toplanır
/// (bkz. [PuckSkinCard]); kart seçilince altta renk şeridi açılır. Premium
/// varyantlar kilitli gösterilir. Seçim kaydedildiğinde sheet kapanır ve seçilen
/// skin geri döner — çağıran taraf puck'ı yeniden kurar.
class PuckSkinPickerSheet {
  static Future<PuckSkin?> show(
    BuildContext context, {
    required PuckSkinRepository repository,
  }) {
    return showModalBottomSheet<PuckSkin>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Harita sekmesi shell'in branch Navigator'ı içinde — root olmadan sheet
      // alt navigasyon barının arkasına çizilir.
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: _PuckSkinPickerBody(repository: repository),
      ),
    );
  }
}

class _PuckSkinPickerBody extends StatefulWidget {
  final PuckSkinRepository repository;

  const _PuckSkinPickerBody({required this.repository});

  @override
  State<_PuckSkinPickerBody> createState() => _PuckSkinPickerBodyState();
}

class _PuckSkinPickerBodyState extends State<_PuckSkinPickerBody> {
  List<PuckSkinCard> _cards = const [];
  String? _selectedKey;

  /// Renk şeridi açık olan grup kartının id'si.
  String? _expandedCardId;

  bool _isLoading = true;
  bool _isSaving = false;
  // Metin değil bayrak tutulur; çeviri build sırasında yapılır.
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });

    try {
      final catalog = await widget.repository.getCatalog();
      if (!mounted) return;

      final cards = PuckSkinCard.fromSkins(catalog.skins);

      setState(() {
        _cards = cards;
        _selectedKey = catalog.selectedKey;
        // Seçili renk bir grubun içindeyse şeridi açık başlat — kullanıcı
        // hangi rengi kullandığını görsün.
        _expandedCardId = cards
            .where((c) => c.isGroup && c.containsKey(catalog.selectedKey))
            .map((c) => c.id)
            .firstOrNull;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _isLoading = false;
      });
    }
  }

  void _onCardTap(PuckSkinCard card) {
    // Gruplu kart: rengi şeritten seçtir. Tekil kart: doğrudan uygula.
    if (card.isGroup) {
      setState(() {
        _expandedCardId = _expandedCardId == card.id ? null : card.id;
      });
      return;
    }

    _applySelection(card.variants.first);
  }

  Future<void> _applySelection(PuckSkin skin) async {
    if (_isSaving) return;

    if (!skin.isUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.puckPremiumOnly),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _selectedKey = skin.key;
    });

    try {
      await widget.repository.selectSkin(skin);
      if (!mounted) return;
      Navigator.of(context).pop(skin);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.puckSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final media = MediaQuery.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: media.size.height * 0.8,
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            24,
            26,
            24,
            media.viewPadding.bottom + 16,
          ),
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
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
              const SizedBox(height: 24),
              Text(
                AppLocalizations.of(context)!.puckAppearanceTitle,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppLocalizations.of(context)!.puckPickerSubtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 18),
              Flexible(child: _buildContent(theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 40,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.puckLoadFailed,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _loadCatalog,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(AppLocalizations.of(context)!.retry),
            ),
          ],
        ),
      );
    }

    if (_cards.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.puckNoneAvailable,
            style: AppTextStyles.bodySmall.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      );
    }

    final expanded = _cards.where((c) => c.id == _expandedCardId).firstOrNull;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.78,
            ),
            itemCount: _cards.length,
            itemBuilder: (context, index) {
              final card = _cards[index];
              return _PuckSkinTile(
                card: card,
                selectedKey: _selectedKey,
                isExpanded: card.id == _expandedCardId,
                onTap: () => _onCardTap(card),
              );
            },
          ),

          // Seçili grup kartının renk şeridi
          if (expanded != null) ...[
            const SizedBox(height: 18),
            _ColorStrip(
              card: expanded,
              selectedKey: _selectedKey,
              onSelect: _applySelection,
            ),
          ],
        ],
      ),
    );
  }
}

/// Grup kartının altında açılan yatay renk seçim şeridi.
class _ColorStrip extends StatelessWidget {
  final PuckSkinCard card;
  final String? selectedKey;
  final ValueChanged<PuckSkin> onSelect;

  const _ColorStrip({
    required this.card,
    required this.selectedKey,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = card.variants
        .where((v) => v.key == selectedKey)
        .firstOrNull;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.onSurface.withValues(alpha: 0.1)),
        color: colorScheme.onSurface.withValues(alpha: 0.03),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${card.title} — Renk',
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              if (selected != null)
                Text(
                  selected.name,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 11,
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: card.variants.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final variant = card.variants[index];
                return _ColorDot(
                  skin: variant,
                  isSelected: variant.key == selectedKey,
                  onTap: () => onSelect(variant),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final PuckSkin skin;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorDot({
    required this.skin,
    required this.isSelected,
    required this.onTap,
  });

  /// "#RRGGBB" → Color. Değer okunamazsa nötr gri döner.
  Color get _color {
    final hex = skin.colorHex?.replaceAll('#', '');
    if (hex == null || hex.length != 6) return const Color(0xFF9E9E9E);
    final value = int.tryParse(hex, radix: 16);
    return value == null ? const Color(0xFF9E9E9E) : Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locked = !skin.isUnlocked;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _color,
          border: Border.all(
            color: isSelected
                ? softBorder
                : colorScheme.onSurface.withValues(alpha: 0.15),
            width: isSelected ? 2.5 : 1,
          ),
        ),
        child: locked
            ? Icon(
                Icons.lock_rounded,
                size: 16,
                color: Colors.white.withValues(alpha: 0.9),
              )
            : (isSelected
                  ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                  : null),
      ),
    );
  }
}

/// Kart köşesindeki küçük etiket — "PLUS" (premium) ve "3D" (modelli) için.
class _SkinBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _SkinBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _PuckSkinTile extends StatelessWidget {
  final PuckSkinCard card;
  final String? selectedKey;
  final bool isExpanded;
  final VoidCallback onTap;

  const _PuckSkinTile({
    required this.card,
    required this.selectedKey,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Kapak, kullanıcının o gruptaki seçili rengini gösterir.
    final skin = card.representative(selectedKey);
    final isSelected = card.containsKey(selectedKey);
    final locked = card.isFullyLocked;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (isSelected || isExpanded) ? softBorder : hairline,
            width: 1,
          ),
          color: (isSelected || isExpanded)
              ? softFill
              : (isDark ? AppColors.darkSurface : Colors.white),
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: locked ? 0.4 : 1,
                    child: CachedNetworkImage(
                      imageUrl: skin.previewImageUrl,
                      fit: BoxFit.contain,
                      placeholder: (context, url) => const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (context, url, error) => Icon(
                        Icons.two_wheeler_rounded,
                        color: colorScheme.onSurface.withValues(alpha: 0.3),
                      ),
                    ),
                  ),

                  if (card.variants.every((v) => v.isPremium))
                    const Align(
                      alignment: Alignment.topRight,
                      child: _SkinBadge(
                        label: 'PLUS',
                        color: Color(0xFF0A84FF),
                      ),
                    ),

                  if (skin.has3DModel)
                    const Align(
                      alignment: Alignment.topLeft,
                      child: _SkinBadge(label: '3D', color: Color(0xFF8B5CF6)),
                    ),

                  if (isSelected)
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: softText,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    card.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: colorScheme.onSurface.withValues(
                        alpha: locked ? 0.5 : 0.9,
                      ),
                    ),
                  ),
                ),
                // Grup kartında renk şeridinin açılabildiğini belli et
                if (card.isGroup)
                  Icon(
                    isExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 14,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
