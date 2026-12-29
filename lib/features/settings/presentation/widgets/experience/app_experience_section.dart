import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/localization/language_provider.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/theme/theme_provider.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/helper_widgets.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_section_header.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_tile.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class AppExperienceSection extends StatefulWidget {
  const AppExperienceSection({super.key});

  @override
  State<AppExperienceSection> createState() => _AppExperienceSectionState();
}

class _AppExperienceSectionState extends State<AppExperienceSection> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(title: l10n.appExperience),

        // 1. GÖRÜNÜM — Tek dokunuşlu Apple / Swiss segmented control
        _AppearanceSegmentedCard(
          isDark: isDark,
          title: l10n.appearance,
          currentMode: themeProvider.themeMode,
          systemLabel: l10n.system,
          lightLabel: l10n.light,
          darkLabel: l10n.dark,
          onChanged: (mode) {
            HapticFeedback.selectionClick();
            themeProvider.setThemeMode(mode);
          },
        ),

        // 2. DİL
        SettingsSelectionTile(
          icon: Icons.language_rounded,
          title: l10n.language,
          currentValue: languageProvider.currentLanguageName,
          options: const ["Türkçe", "English"],
          onSelect: (val) => languageProvider.setLanguage(val),
        ),

        // 3. BİLDİRİMLER
        SettingsTile(
          icon: Icons.notifications_none_rounded,
          title: l10n.notifications,
          trailing: CupertinoSwitch(
            value: _notificationsEnabled,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: isDark
                ? Colors.white.withValues(alpha: 0.16)
                : const Color(0xFFE5E5EA),
            thumbColor: Colors.white,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() => _notificationsEnabled = val);
            },
          ),
        ),
      ],
    );
  }
}

class _AppearanceSegmentedCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final ThemeMode currentMode;
  final String systemLabel;
  final String lightLabel;
  final String darkLabel;
  final ValueChanged<ThemeMode> onChanged;

  const _AppearanceSegmentedCard({
    required this.isDark,
    required this.title,
    required this.currentMode,
    required this.systemLabel,
    required this.lightLabel,
    required this.darkLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final trackBg = isDark
        ? AppColors.darkSurfaceContainer
        : const Color(0xFFF0F0F3);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    final modes = <({ThemeMode mode, String label, IconData icon})>[
      (
        mode: ThemeMode.system,
        label: systemLabel,
        icon: Icons.brightness_auto_rounded,
      ),
      (mode: ThemeMode.light, label: lightLabel, icon: Icons.light_mode_rounded),
      (mode: ThemeMode.dark, label: darkLabel, icon: Icons.dark_mode_rounded),
    ];

    final activeIndex = modes
        .indexWhere((item) => item.mode == currentMode)
        .clamp(0, modes.length - 1);
    final alignment = Alignment(-1.0 + (activeIndex * 1.0), 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 28,
                child: Icon(
                  Icons.dark_mode_rounded,
                  color: softText,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                title,
                style: AppTextStyles.medium.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 15.5,
                  letterSpacing: -0.15,
                  color: primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: trackBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: hairline, width: 1),
            ),
            child: Stack(
              children: [
                AnimatedAlign(
                  alignment: alignment,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                    widthFactor: 1 / 3,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: softFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: softBorder, width: 1),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: modes.map((item) {
                    final isSelected = item.mode == currentMode;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(item.mode),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.icon,
                              size: 15,
                              color: isSelected ? softText : secondaryText,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected ? softText : secondaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
