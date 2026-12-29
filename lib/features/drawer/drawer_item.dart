import 'package:flutter/material.dart';
import 'package:helmove/core/theme/text_styles.dart';

class DrawerItem extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  final IconData? icon;
  final String? iconPath;

  final bool isDestructive;
  final Color? iconColor;
  final Color? textColor;
  final Color? backgroundColor;

  const DrawerItem({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.iconPath,
    this.isDestructive = false,
    this.iconColor,
    this.textColor,
    this.backgroundColor,
  }) : assert(icon != null || iconPath != null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final effectiveColor = isDestructive
        ? theme.colorScheme.error
        : (iconColor ?? theme.colorScheme.primary);

    final effectiveTextColor = isDestructive
        ? theme.colorScheme.error
        : (textColor ?? theme.colorScheme.onSurface);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
        leading: icon != null
            ? Icon(icon, size: 24, color: effectiveColor)
            : Image.asset(
                iconPath!,
                width: 24,
                height: 24,
                color: effectiveColor,
              ),
        title: Text(
          title,
          style: AppTextStyles.regular.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: effectiveTextColor,
          ),
        ),
        trailing: !isDestructive
            ? Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: theme.colorScheme.outline,
              )
            : null,
      ),
    );
  }
}
