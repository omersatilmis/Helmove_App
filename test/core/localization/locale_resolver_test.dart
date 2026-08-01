import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helmove/core/localization/locale_resolver.dart';

/// Öncelik sözleşmesi: kayıtlı tercih > cihaz dili > tr.
///
/// Kritik olan ikinci madde: kullanıcı ayarlardan bir dil seçtiyse cihaz dili
/// ne olursa olsun o tercih korunmalı.
void main() {
  group('LocaleResolver', () {
    test('kayıtlı tercih cihaz dilini ezer', () {
      final code = LocaleResolver.resolveLanguageCode(
        saved: 'en',
        deviceLocales: const [Locale('tr')],
      );

      expect(code, 'en');
    });

    test('kayıtlı tercih yoksa cihaz dili kullanılır', () {
      final code = LocaleResolver.resolveLanguageCode(
        deviceLocales: const [Locale('en')],
      );

      expect(code, 'en');
    });

    test('cihazın tercih listesinden desteklenen ilk dil seçilir', () {
      // Telefon [Almanca, İngilizce, Türkçe] sıralı — Almanca desteklenmiyor,
      // İngilizce'ye düşmeli (Türkçe'ye değil).
      final code = LocaleResolver.resolveLanguageCode(
        deviceLocales: const [Locale('de'), Locale('en'), Locale('tr')],
      );

      expect(code, 'en');
    });

    test('desteklenmeyen cihaz dili Türkçeye düşer', () {
      final code = LocaleResolver.resolveLanguageCode(
        deviceLocales: const [Locale('de'), Locale('fr')],
      );

      expect(code, LocaleResolver.fallbackLanguageCode);
    });

    test('eski sürümden kalmış geçersiz tercih yok sayılır', () {
      final code = LocaleResolver.resolveLanguageCode(
        saved: 'xx',
        deviceLocales: const [Locale('en')],
      );

      expect(code, 'en');
    });

    test('boş tercih yok sayılır', () {
      final code = LocaleResolver.resolveLanguageCode(
        saved: '   ',
        deviceLocales: const [Locale('en')],
      );

      expect(code, 'en');
    });

    test('cihaz dili hiç yoksa Türkçe', () {
      final code = LocaleResolver.resolveLanguageCode(deviceLocales: const []);

      expect(code, 'tr');
    });

    test('resolveLocale aynı sonucu Locale olarak verir', () {
      final locale = LocaleResolver.resolveLocale(
        saved: 'en',
        deviceLocales: const [Locale('tr')],
      );

      expect(locale, const Locale('en'));
    });
  });
}
