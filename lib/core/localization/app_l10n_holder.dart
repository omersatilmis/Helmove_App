import 'package:flutter/widgets.dart';

import 'package:helmove/l10n/app_localizations.dart';

/// Widget ağacına erişimi olmayan yerler için aktif dilin çevirileri.
///
/// NORMALDE KULLANILMAZ. Çeviri her zaman `AppLocalizations.of(context)` ile
/// alınmalı; bu holder yalnızca gerçekten [BuildContext] bulunmayan ve metnin
/// yine de kullanıcıya göründüğü durumlar için var:
///
/// * CallKit / sistem arama ekranı etiketleri (bloc içinden çağrılıyor)
/// * platform bildirimleri
///
/// [MyApp] her build'de [locale]'i günceller; uygulama açılmadan önce
/// çağrılırsa [maybeCurrent] null döner, çağıran taraf yedeğe düşmelidir.
class AppL10nHolder {
  const AppL10nHolder._();

  static AppLocalizations? _current;

  /// Aktif çeviriler; henüz hazır değilse null.
  static AppLocalizations? get maybeCurrent => _current;

  /// [MyApp.build] içinden çağrılır — dil değişince tazelenir.
  static void update(BuildContext context) {
    _current = AppLocalizations.of(context);
  }

  /// Dil bilinmiyorsa [fallback] döner.
  static String textOr(
    String Function(AppLocalizations l10n) pick,
    String fallback,
  ) {
    final l10n = _current;
    return l10n == null ? fallback : pick(l10n);
  }
}
