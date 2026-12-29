// expansion, switch, bottom sheet gibi yardımcı widgetlar (Apple / Swiss minimal)

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';

// -----------------------------------------------------------------------------
// 1. GENEL EXPANSION TILE
// -----------------------------------------------------------------------------
class SettingsExpansionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  const SettingsExpansionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accentText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: secondaryText,
          collapsedIconColor: secondaryText.withValues(alpha: 0.6),
          // Apple / Swiss minimal: ikonun arkasında çembersel dolgu yok
          leading: SizedBox(
            width: 28,
            child: Icon(icon, color: accentText, size: 22),
          ),
          title: Text(
            title,
            style: AppTextStyles.medium.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15.5,
              letterSpacing: -0.15,
              color: primaryText,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12.5,
                    color: secondaryText,
                  ),
                )
              : null,
          children: children,
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. SEÇİMLİ EXPANSION TILE (Dil, Tema vb.)
// -----------------------------------------------------------------------------
class SettingsSelectionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String currentValue;
  final List<String> options;
  final Function(String) onSelect;

  const SettingsSelectionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.currentValue,
    required this.options,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return SettingsExpansionTile(
      icon: icon,
      title: title,
      subtitle: currentValue,
      children: options.map((option) {
        final isSelected = option == currentValue;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Material(
            color: isSelected ? softFill : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: ListTile(
            dense: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text(
              option,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? softText : primaryText,
                fontSize: 14,
              ),
            ),
            trailing: isSelected
                ? Icon(Icons.check_rounded, color: softText, size: 19)
                : null,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(option);
            },
            ),
          ),
        );
      }).toList(),
    );
  }
}

// -----------------------------------------------------------------------------
// 3. SWITCH TILE (Apple CupertinoSwitch)
// -----------------------------------------------------------------------------
class SettingsSwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final Function(bool) onChanged;

  const SettingsSwitchTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTextStyles.medium.copyWith(
                    color: primaryText,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: secondaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          CupertinoSwitch(
            value: value,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: isDark
                ? Colors.white.withValues(alpha: 0.16)
                : const Color(0xFFE5E5EA),
            thumbColor: Colors.white,
            onChanged: (next) {
              HapticFeedback.selectionClick();
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 4. ACTION TILE
// -----------------------------------------------------------------------------
class SettingsActionTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const SettingsActionTile({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accentText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      leading: Icon(icon, size: 20, color: secondaryText),
      title: Text(
        title,
        style: AppTextStyles.medium.copyWith(
          color: primaryText,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppTextStyles.medium.copyWith(
              color: accentText,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: secondaryText.withValues(alpha: 0.55),
          ),
        ],
      ),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

// -----------------------------------------------------------------------------
// 5. BOTTOM SHEET AÇICI
// -----------------------------------------------------------------------------
void showSettingsBottomSheet(
  BuildContext context,
  String title,
  List<String> options,
  Function(String) onSelect,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final sheetBg = isDark ? AppColors.darkSurface : const Color(0xFFF6F6F8);
  final cardBg = isDark ? AppColors.darkSurfaceContainer : Colors.white;
  final hairline = isDark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.06);
  final primaryText =
      isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
  final secondaryText =
      isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

  showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    backgroundColor: sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.22)
                      : Colors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  title,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: hairline, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                  children: [
                    for (var i = 0; i < options.length; i++) ...[
                      ListTile(
                        title: Text(
                          options[i],
                          style: AppTextStyles.medium.copyWith(
                            fontWeight: FontWeight.w500,
                            color: primaryText,
                          ),
                        ),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(options[i]);
                          Navigator.pop(context);
                        },
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: secondaryText.withValues(alpha: 0.55),
                        ),
                      ),
                      if (i < options.length - 1)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: hairline,
                        ),
                    ],
                  ],
                ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
