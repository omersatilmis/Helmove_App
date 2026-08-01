import 'package:helmove/core/error/app_error_code_l10n.dart';
import 'package:helmove/core/error/failures.dart';
import 'package:helmove/l10n/app_localizations.dart';

extension FailureL10n on Failure {
  /// Kullanıcıya gösterilecek metin.
  ///
  /// Sunucu bir açıklama gönderdiyse o kullanılır (backend'in dilinde);
  /// göndermediyse hata kodunun aktif dildeki karşılığı gösterilir. Böylece
  /// mesaj asla boş kalmaz.
  String userText(AppLocalizations l10n) =>
      message.trim().isEmpty ? code.text(l10n) : message;
}

/// Bloc state'lerinde `String?` olarak taşınan hata metinleri için: boş/null
/// gelirse aktif dildeki genel hata metnine düşer.
String resolveErrorText(String? raw, AppLocalizations l10n) =>
    errorTextOr(raw, l10n.errUnknown);

/// `raw ?? fallback` yerine kullanılır.
///
/// Sunucu açıklama göndermediğinde hata metni artık BOŞ STRING olabiliyor
/// (eskiden data katmanında Türkçe sabit vardı). `??` boş string'i yakalamaz
/// ve ekranda boşluk görünür; bu yardımcı ikisini birlikte ele alır.
String errorTextOr(String? raw, String fallback) =>
    (raw == null || raw.trim().isEmpty) ? fallback : raw;
