import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'locale_resolver.dart';

/// Uygulama dilini tutar.
///
/// İlk açılışta **cihazın dili** kullanılır (destekliyorsak); kullanıcı
/// ayarlardan bir dil seçtiği anda tercih kalıcı hâle gelir ve cihaz dili
/// değişse bile korunur.
class LanguageProvider extends ChangeNotifier {
  /// Başlangıç değeri senkron çözülür — kayıtlı tercih okunana kadar
  /// yanlış dille bir kare çizilmesin diye.
  Locale _locale = LocaleResolver.resolveLocale();

  Locale get locale => _locale;

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(LocaleResolver.languageCodeKey);
      if (saved == null) return; // Cihaz dili geçerli kalsın.

      final resolved = LocaleResolver.resolveLocale(saved: saved);
      if (resolved.languageCode == _locale.languageCode) return;

      _locale = resolved;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading language: $e');
    }
  }

  String get currentLanguageName =>
      _locale.languageCode == 'en' ? 'English' : 'Türkçe';

  /// Kullanıcının ayarlardan seçtiği dili uygular ve kalıcılaştırır.
  Future<void> setLanguage(String languageName) async {
    final languageCode = _getCodeFromName(languageName);
    _locale = Locale(languageCode);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(LocaleResolver.languageCodeKey, languageCode);
    } catch (e) {
      debugPrint('Error saving language: $e');
    }
  }

  String _getCodeFromName(String name) {
    switch (name) {
      case 'English':
        return 'en';
      case 'Türkçe':
      default:
        return 'tr';
    }
  }
}
