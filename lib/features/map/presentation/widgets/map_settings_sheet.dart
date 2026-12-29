import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import '../models/map_style_type.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Harita sağ üstteki ayarlar FAB'ından açılan Apple / SwiftUI tarzı sheet —
/// harita türü seçimi, CupertinoSwitch ile koyu tema ve opsiyonel modüller.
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
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: _MapSettingsSheetBody(
          currentType: currentType,
          onTypeSelected: (type) {
            HapticFeedback.selectionClick();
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
    (MapStyleType.modern, Icons.map_rounded, l10n.mapStyleModern),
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
    final isDarkTheme = _isDark;
    final media = MediaQuery.of(context);
    final l10n = AppLocalizations.of(context)!;
    final options = _options(l10n);

    final sheetBg = isDarkTheme
        ? AppColors.darkSurface.withValues(alpha: 0.94)
        : const Color(0xFFF6F6F8).withValues(alpha: 0.96);
    final cardBg = isDarkTheme
        ? AppColors.darkSurfaceContainer
        : Colors.white;
    final hairline = isDarkTheme
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDarkTheme ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText = isDarkTheme
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: media.size.height * 0.9,
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            media.viewPadding.bottom + 18,
          ),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(
              top: BorderSide(color: hairline, width: 1),
              left: BorderSide(color: hairline, width: 1),
              right: BorderSide(color: hairline, width: 1),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: isDarkTheme
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.mapSettingsTitle,
                        style: AppTextStyles.h3.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: primaryText,
                        ),
                      ),
                    ),
                    Material(
                      color: isDarkTheme
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.06),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: secondaryText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    l10n.mapTypeLabel.toUpperCase(),
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11.5,
                      letterSpacing: 0.6,
                      color: secondaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: hairline, width: 1),
                  ),
                  child: Row(
                    children: [
                      for (final option in options) ...[
                        Expanded(
                          child: _MapTypeChip(
                            icon: option.$2,
                            title: option.$3,
                            selected: widget.currentType == option.$1,
                            isDark: isDarkTheme,
                            onTap: () => widget.onTypeSelected(option.$1),
                          ),
                        ),
                        if (option != options.last) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: hairline, width: 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isDarkTheme
                              ? AppColors.darkPrimarySoftFill
                              : AppColors.lightPrimarySoftFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: isDarkTheme
                              ? AppColors.darkPrimarySoftText
                              : AppColors.lightPrimarySoftText,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.darkTheme,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                      ),
                      // Gerçek Apple / iOS Switch
                      CupertinoSwitch(
                        value: _isDark,
                        activeTrackColor: AppColors.primary,
                        inactiveTrackColor: isDarkTheme
                            ? Colors.white.withValues(alpha: 0.16)
                            : const Color(0xFFE5E5EA),
                        thumbColor: Colors.white,
                        onChanged: (value) {
                          HapticFeedback.selectionClick();
                          setState(() => _isDark = value);
                          widget.onDarkModeChanged(value);
                        },
                      ),
                    ],
                  ),
                ),
                if (widget.puckSection != null) ...[
                  const SizedBox(height: 12),
                  widget.puckSection!,
                ],
                if (widget.liveShareSection != null) ...[
                  const SizedBox(height: 12),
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

  const PuckSkinOption({
    super.key,
    required this.selectedName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurfaceContainer : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: hairline, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkPrimarySoftFill
                      : AppColors.lightPrimarySoftFill,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.two_wheeler_rounded,
                  color: isDark
                      ? AppColors.darkPrimarySoftText
                      : AppColors.lightPrimarySoftText,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.puckAppearanceTitle,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedName ??
                          AppLocalizations.of(context)!.puckAppearanceSubtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: secondaryText.withValues(alpha: 0.6),
                size: 20,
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

  const LiveShareOption({
    super.key,
    required this.isSharing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const accent = Color(0xFF0A84FF); // iOS System Blue
    final cardBg = isSharing
        ? accent.withValues(alpha: isDark ? 0.16 : 0.10)
        : (isDark ? AppColors.darkSurfaceContainer : Colors.white);
    final border = isSharing
        ? accent.withValues(alpha: isDark ? 0.45 : 0.35)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.06));
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isSharing
                      ? Icons.stop_circle_rounded
                      : Icons.share_location_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isSharing
                                ? AppLocalizations.of(context)!.stopSharing
                                : AppLocalizations.of(
                                    context,
                                  )!.shareMyLiveLocation,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isSharing) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Text(
                              'PLUS',
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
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
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: secondaryText.withValues(alpha: 0.6),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Harita türü seçenekleri için kompakt, Soft Tinted Apple / SwiftUI seçici.
class _MapTypeChip extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _MapTypeChip({
    required this.icon,
    required this.title,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark
              ? AppColors.darkPrimarySoftFill
              : AppColors.lightPrimarySoftFill)
        : Colors.transparent;
    final border = selected
        ? (isDark
              ? AppColors.darkPrimarySoftBorder
              : AppColors.lightPrimarySoftBorder)
        : Colors.transparent;
    final fg = selected
        ? (isDark
              ? AppColors.darkPrimarySoftText
              : AppColors.lightPrimarySoftText)
        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 22),
            const SizedBox(height: 5),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
