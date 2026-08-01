import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:helmove/core/theme/text_styles.dart';
import '../models/map_style_type.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Harita sağ üstteki ayarlar FAB'ından açılan sheet — harita türü seçimi ve
/// (varsa) canlı konum paylaşımı girişi. Görsel dil `QuickActionsBottomSheet`
/// ile aynı (blur backdrop, yuvarlatılmış üst köşeler).
class MapSettingsSheet {
  static Future<void> show(
    BuildContext context, {
    required MapStyleType currentType,
    required ValueChanged<MapStyleType> onTypeSelected,
    required bool isDarkMode,
    required ValueChanged<bool> onDarkModeChanged,
    Widget? liveShareSection,
    Widget? puckSection,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Harita sekmesi shell'in branch Navigator'ı içinde; root olmadan sheet
      // alt navigasyon barının ARKASINA çizilir (extendBody: true).
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: _MapSettingsSheetBody(
          currentType: currentType,
          onTypeSelected: (type) {
            Navigator.of(sheetContext).pop();
            onTypeSelected(type);
          },
          initialDarkMode: isDarkMode,
          onDarkModeChanged: onDarkModeChanged,
          liveShareSection: liveShareSection,
          puckSection: puckSection,
        ),
      ),
    );
  }
}

class _MapSettingsSheetBody extends StatefulWidget {
  final MapStyleType currentType;
  final ValueChanged<MapStyleType> onTypeSelected;
  final bool initialDarkMode;
  final ValueChanged<bool> onDarkModeChanged;
  final Widget? liveShareSection;
  final Widget? puckSection;

  const _MapSettingsSheetBody({
    required this.currentType,
    required this.onTypeSelected,
    required this.initialDarkMode,
    required this.onDarkModeChanged,
    required this.liveShareSection,
    required this.puckSection,
  });

  @override
  State<_MapSettingsSheetBody> createState() => _MapSettingsSheetBodyState();
}

class _MapSettingsSheetBodyState extends State<_MapSettingsSheetBody> {
  // Sheet açıkken tema değişince switch anında yansısın diye lokal tutulur.
  late bool _isDark = widget.initialDarkMode;

  /// Etiketler aktif dile göre çözülür, o yüzden liste const değil.
  static List<(MapStyleType, IconData, String)> _options(
    AppLocalizations l10n,
  ) => [
    (MapStyleType.modern, Icons.location_city_rounded, l10n.mapStyleModern),
    (
      MapStyleType.satellite,
      Icons.satellite_alt_rounded,
      l10n.mapStyleSatellite,
    ),
    (
      MapStyleType.navigation,
      Icons.navigation_rounded,
      l10n.mapStyleNavigation,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final media = MediaQuery.of(context);
    final l10n = AppLocalizations.of(context)!;
    final options = _options(l10n);

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: media.size.height * 0.9),
        child: Container(
          padding: EdgeInsets.fromLTRB(24, 26, 24, media.viewPadding.bottom + 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: SingleChildScrollView(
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
                  l10n.mapSettingsTitle,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.mapTypeLabel,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final option in options) ...[
                      Expanded(
                        child: _MapTypeChip(
                          icon: option.$2,
                          title: option.$3,
                          selected: widget.currentType == option.$1,
                          onTap: () => widget.onTypeSelected(option.$1),
                        ),
                      ),
                      if (option != options.last) const SizedBox(width: 10),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: colorScheme.onSurface.withValues(alpha: 0.1),
                    ),
                    color: colorScheme.onSurface.withValues(alpha: 0.03),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: colorScheme.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.darkTheme,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Switch(
                        value: _isDark,
                        onChanged: (value) {
                          setState(() => _isDark = value);
                          widget.onDarkModeChanged(value);
                        },
                      ),
                    ],
                  ),
                ),
                if (widget.puckSection != null) ...[
                  const SizedBox(height: 18),
                  Divider(color: colorScheme.onSurface.withValues(alpha: 0.08)),
                  const SizedBox(height: 14),
                  widget.puckSection!,
                ],
                if (widget.liveShareSection != null) ...[
                  const SizedBox(height: 18),
                  Divider(color: colorScheme.onSurface.withValues(alpha: 0.08)),
                  const SizedBox(height: 14),
                  widget.liveShareSection!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Motor Görünümü" satırı — [MapSettingsSheet]'in `puckSection` slotuna
/// map_page.dart tarafından geçirilir. Tıklanınca puck seçim sheet'i açılır.
class PuckSkinOption extends StatelessWidget {
  /// Seçili varyantın adı; henüz yüklenmediyse null.
  final String? selectedName;
  final VoidCallback onTap;

  const PuckSkinOption({super.key, required this.selectedName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colorScheme.onSurface.withValues(alpha: 0.1),
            ),
            color: colorScheme.onSurface.withValues(alpha: 0.03),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.two_wheeler_rounded,
                  color: colorScheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.puckAppearanceTitle,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedName ??
                          AppLocalizations.of(context)!.puckAppearanceSubtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Canlı konumumu paylaş" satırı — [MapSettingsSheet]'in `liveShareSection`
/// slotuna map_page.dart tarafından geçirilir (premium gating map_page'de).
class LiveShareOption extends StatelessWidget {
  final bool isSharing;
  final VoidCallback onTap;

  const LiveShareOption({super.key, required this.isSharing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSharing
                  ? const Color(0xFF2193b0).withValues(alpha: 0.6)
                  : colorScheme.onSurface.withValues(alpha: 0.1),
              width: isSharing ? 1.5 : 1,
            ),
            color: isSharing
                ? const Color(0xFF2193b0).withValues(alpha: 0.1)
                : colorScheme.onSurface.withValues(alpha: 0.03),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2193b0).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isSharing
                      ? Icons.stop_circle_rounded
                      : Icons.share_location_rounded,
                  color: const Color(0xFF2193b0),
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isSharing
                              ? AppLocalizations.of(context)!.stopSharing
                              : AppLocalizations.of(
                                  context,
                                )!.shareMyLiveLocation,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        if (!isSharing) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2193b0),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'PLUS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isSharing
                          ? AppLocalizations.of(context)!.yourRideIsLive
                          : AppLocalizations.of(
                              context,
                            )!.yourRideIsLiveSubtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Harita türü seçenekleri için kompakt, yan yana dizilen kart — ikon +
/// tek satır etiket, açıklama metni yok (kullanıcı geri bildirimi: sheet çok
/// yer kaplıyordu ve altta uzun listede alt navigasyon barına denk geliyordu).
class _MapTypeChip extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _MapTypeChip({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? colorScheme.primary.withValues(alpha: 0.6)
                  : colorScheme.onSurface.withValues(alpha: 0.1),
              width: selected ? 1.5 : 1,
            ),
            color: selected
                ? colorScheme.primary.withValues(alpha: 0.08)
                : colorScheme.onSurface.withValues(alpha: 0.03),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurface.withValues(alpha: 0.7),
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
