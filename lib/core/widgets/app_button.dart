import 'package:flutter/material.dart';
import 'package:helmove/core/theme/app_colors.dart';

enum AppButtonVariant {
  primary,
  secondary,
  danger,
}

enum AppButtonStyle {
  filled,
  outlined,
  text,
}

enum AppButtonSize {
  small,
  medium,
  large,
}

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;

  final AppButtonVariant variant;
  final AppButtonStyle style;
  final AppButtonSize size;

  final bool isLoading;
  final bool isFullWidth;
  final double? width;
  final BorderRadius? borderRadius;

  final IconData? icon;
  final bool iconRight;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.style = AppButtonStyle.filled,
    this.size = AppButtonSize.medium,
    this.isLoading = false,
    this.isFullWidth = false,
    this.width,
    this.borderRadius,
    this.icon,
    this.iconRight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Butonun pasif olma durumu (tıklama fonksiyonu yoksa veya yükleniyorsa)
    final bool disabled = onPressed == null || isLoading;

    final Color bgColor = _backgroundColor(isDark);
    final Color borderColor = _borderColor(isDark);
    final Color textColor = _textColor(isDark);

    return Opacity(
      opacity: disabled ? 0.5 : 1.0,
      child: SizedBox(
        width: isFullWidth ? double.infinity : width,
        height: _height,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: _radius,
            child: Ink(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: _radius,
                border: style == AppButtonStyle.text
                    ? null
                    : Border.all(color: borderColor, width: 1),
              ),
              child: Center(
                child: isLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(textColor),
                        ),
                      )
                    : _content(textColor),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ---- CONTENT ----
  Widget _content(Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null && !iconRight) ...[
          Icon(icon, size: _iconSize, color: textColor),
          const SizedBox(width: 8),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: _fontSize,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        if (icon != null && iconRight) ...[
          const SizedBox(width: 8),
          Icon(icon, size: _iconSize, color: textColor),
        ],
      ],
    );
  }

  /// ---- COLORS (Soft Tinted Apple/SwiftUI palet) ----
  Color _textColor(bool isDark) {
    switch (variant) {
      case AppButtonVariant.primary:
        return isDark
            ? AppColors.darkPrimarySoftText
            : AppColors.lightPrimarySoftText;
      case AppButtonVariant.secondary:
        return isDark
            ? AppColors.darkNeutralSoftText
            : AppColors.lightNeutralSoftText;
      case AppButtonVariant.danger:
        return isDark
            ? AppColors.darkDangerSoftText
            : AppColors.lightDangerSoftText;
    }
  }

  Color _borderColor(bool isDark) {
    switch (variant) {
      case AppButtonVariant.primary:
        return isDark
            ? AppColors.darkPrimarySoftBorder
            : AppColors.lightPrimarySoftBorder;
      case AppButtonVariant.secondary:
        return isDark
            ? AppColors.darkNeutralSoftBorder
            : AppColors.lightNeutralSoftBorder;
      case AppButtonVariant.danger:
        return isDark
            ? AppColors.darkDangerSoftBorder
            : AppColors.lightDangerSoftBorder;
    }
  }

  Color _backgroundColor(bool isDark) {
    if (style != AppButtonStyle.filled) {
      return Colors.transparent;
    }
    switch (variant) {
      case AppButtonVariant.primary:
        return isDark
            ? AppColors.darkPrimarySoftFill
            : AppColors.lightPrimarySoftFill;
      case AppButtonVariant.secondary:
        return isDark
            ? AppColors.darkNeutralSoftFill
            : AppColors.lightNeutralSoftFill;
      case AppButtonVariant.danger:
        return isDark
            ? AppColors.darkDangerSoftFill
            : AppColors.lightDangerSoftFill;
    }
  }

  /// ---- SIZES ----
  double get _height {
    switch (size) {
      case AppButtonSize.small:
        return 36;
      case AppButtonSize.medium:
        return 44;
      case AppButtonSize.large:
        return 52;
    }
  }

  double get _fontSize {
    switch (size) {
      case AppButtonSize.small:
        return 13;
      case AppButtonSize.medium:
        return 15;
      case AppButtonSize.large:
        return 16;
    }
  }

  double get _iconSize {
    switch (size) {
      case AppButtonSize.small:
        return 16;
      case AppButtonSize.medium:
        return 18;
      case AppButtonSize.large:
        return 20;
    }
  }

  BorderRadius get _radius => borderRadius ?? BorderRadius.circular(999);
}

