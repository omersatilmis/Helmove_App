import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Uygulama dilini belirlemenin tek kaynağı.
///
/// Öncelik sırası:
/// 1. Kullanıcının ayarlardan seçtiği dil (kalıcı)
/// 2. Cihazın dil tercihi — desteklediğimiz ilk dil
/// 3. Türkçe
///
/// Hem [LanguageProvider] hem [LocaleInterceptor] buradan okur; eskiden ikisi
/// de ayrı ayrı sabit `'tr'`'ye düşüyordu ve birbirinden habersizdi.
class LocaleResolver {
  const LocaleResolver._();

  /// SharedPreferences anahtarı.
  static const String languageCodeKey = 'language_code';

  /// Cihaz dili de desteklenmiyorsa kullanılan dil.
  static const String fallbackLanguageCode = 'tr';

  static bool isSupported(String? languageCode) {
    if (languageCode == null || languageCode.trim().isEmpty) return false;
    return AppLocalizations.supportedLocales.any(
      (locale) => locale.languageCode == languageCode,
    );
  }

  /// [saved] kullanıcının kaydettiği tercih (yoksa null).
  /// [deviceLocales] verilmezse cihazın tercih listesi okunur — test için
  /// dışarıdan geçilebilir.
  static String resolveLanguageCode({
    String? saved,
    List<Locale>? deviceLocales,
  }) {
    final preference = saved?.trim();
    if (isSupported(preference)) return preference!;

    // Cihaz birden fazla dil tercihi taşıyabilir (ör. [de, en, tr]);
    // desteklediğimiz ilkini seçmek en yakın eşleşmeyi verir.
    final locales = deviceLocales ?? ui.PlatformDispatcher.instance.locales;
    for (final locale in locales) {
      if (isSupported(locale.languageCode)) return locale.languageCode;
    }

    return fallbackLanguageCode;
  }

  static Locale resolveLocale({String? saved, List<Locale>? deviceLocales}) =>
      Locale(
        resolveLanguageCode(saved: saved, deviceLocales: deviceLocales),
      );
}
