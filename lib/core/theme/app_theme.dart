import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Status Bar rengi için
import 'package:helmove/core/theme/app_colors.dart';

class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // ☀️ LIGHT THEME
  // ---------------------------------------------------------------------------
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Urbanist',
      // Material 3'ün beyaz noktalı InkSparkle shader parıltısını kapat —
      // Apple / Swiss minimal basılma efekti.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: const Color(0x0A000000),

      // Renk Şeması
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.darkSurface, // İkincil renk olarak koyu ton
        onSecondary: Colors.white,
        error: AppColors.error,
        errorContainer: Color(0xFFFFDAD6),
        onErrorContainer: Color(0xFF410002),
        surface: AppColors.lightBackground,
        onSurface: AppColors.lightTextPrimary,
        surfaceContainerLow: AppColors.lightSurface, // Kart zeminleri
      ),

      // Arka Plan
      scaffoldBackgroundColor: AppColors.lightBackground,

      // App Bar Teması
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: 'Urbanist',
          color: AppColors.lightTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark, // Saat/Pil siyah olsun
      ),

      // Buton Teması (Dolu — Soft Tinted Full Rounded)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.lightPrimarySoftFill,
          foregroundColor: AppColors.lightPrimarySoftText,
          disabledBackgroundColor: AppColors.lightNeutralSoftFill,
          disabledForegroundColor:
              AppColors.lightTextSecondary.withValues(alpha: 0.55),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.lightPrimarySoftBorder, width: 1),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 22),
        ),
      ),

      // FilledButton Teması (Soft Tinted Full Rounded — sert #FF6F00 yerine)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lightPrimarySoftFill,
          foregroundColor: AppColors.lightPrimarySoftText,
          disabledBackgroundColor: AppColors.lightNeutralSoftFill,
          disabledForegroundColor:
              AppColors.lightTextSecondary.withValues(alpha: 0.55),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.lightPrimarySoftBorder, width: 1),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 22),
        ),
      ),

      // Outlined Button Teması (Kenarlıklı Pill)
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.lightPrimarySoftText,
          side: const BorderSide(
            color: AppColors.lightPrimarySoftBorder,
            width: 1,
          ),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 22),
        ),
      ),

      // TextButton Teması (Pill)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.lightPrimarySoftText,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),

      // Input (TextField) Teması - Full Rounded Pill
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(
            color: AppColors.lightNeutralSoftBorder,
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(
            color: AppColors.lightNeutralSoftBorder,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(
            color: AppColors.lightPrimarySoftBorder,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppColors.error, width: 1.4),
        ),
        labelStyle: const TextStyle(color: AppColors.lightTextSecondary),
        hintStyle: TextStyle(
          color: AppColors.lightTextSecondary.withAlpha(150),
        ),
      ),

      // Checkbox Teması
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
        side: const BorderSide(color: AppColors.lightTextSecondary, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🌙 DARK THEME
  // ---------------------------------------------------------------------------
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Urbanist',
      // Material 3'ün beyaz noktalı InkSparkle shader parıltısını kapat —
      // Apple / Swiss minimal basılma efekti.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: const Color(0x0DFFFFFF),

      // Renk Şeması
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary, // Dark modda da aynı turuncu parlasın
        onPrimary: Colors.white,
        secondary: AppColors.lightSurface,
        onSecondary: AppColors.darkBackground,
        error: AppColors.error,
        errorContainer: Color(0xFF93000A),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: AppColors.darkBackground, // Sıcak Antrasit Zemin
        onSurface: AppColors.darkTextPrimary,
        surfaceContainerLow: AppColors.darkSurface,
      ),

      // Arka Plan
      scaffoldBackgroundColor: AppColors.darkBackground,

      // App Bar Teması
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: 'Urbanist',
          color: AppColors.darkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light, // Saat/Pil beyaz olsun
      ),

      // Buton Teması (Dolu — Soft Tinted Full Rounded)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkPrimarySoftFill,
          foregroundColor: AppColors.darkPrimarySoftText,
          disabledBackgroundColor: AppColors.darkNeutralSoftFill,
          disabledForegroundColor:
              AppColors.darkTextSecondary.withValues(alpha: 0.5),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.darkPrimarySoftBorder, width: 1),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 22),
        ),
      ),

      // FilledButton Teması (Soft Tinted Full Rounded — sert #FF6F00 yerine)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.darkPrimarySoftFill,
          foregroundColor: AppColors.darkPrimarySoftText,
          disabledBackgroundColor: AppColors.darkNeutralSoftFill,
          disabledForegroundColor:
              AppColors.darkTextSecondary.withValues(alpha: 0.5),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.darkPrimarySoftBorder, width: 1),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 22),
        ),
      ),

      // Outlined Button Teması (Kenarlıklı Pill)
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkPrimarySoftText,
          side: const BorderSide(
            color: AppColors.darkPrimarySoftBorder,
            width: 1,
          ),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 22),
        ),
      ),

      // TextButton Teması (Pill)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkPrimarySoftText,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),

      // Input (TextField) Teması - Dark Mode Full Rounded Pill
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(
            color: AppColors.darkNeutralSoftBorder,
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(
            color: AppColors.darkNeutralSoftBorder,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(
            color: AppColors.darkPrimarySoftBorder,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppColors.error, width: 1.4),
        ),
        labelStyle: const TextStyle(color: AppColors.darkTextSecondary),
        hintStyle: TextStyle(color: AppColors.darkTextSecondary.withAlpha(150)),
      ),

      // Checkbox Teması
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
        side: const BorderSide(color: AppColors.darkTextSecondary, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}
