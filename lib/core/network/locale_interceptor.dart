import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:helmove/core/localization/locale_resolver.dart';

/// Her isteğe `Accept-Language` başlığı ekler.
///
/// Backend, kullanıcıya dönen içerikleri (ör. anasayfa vizör mesajı) bu başlığa
/// göre seçiyor. Başlık gitmezse sunucu varsayılan dile (tr) düşer — yani dili
/// İngilizce olan kullanıcı Türkçe içerik görürdü.
///
/// Dil çözümü [LocaleResolver] üzerinden yapılır; interceptor'ın
/// [BuildContext]'i olmadığı için `Localizations` kullanılamaz. Böylece
/// arayüzün gösterdiği dil ile sunucudan istenen dil **her zaman aynı** olur —
/// eskiden ikisi ayrı ayrı sabit `'tr'`'ye düşüyordu.
class LocaleInterceptor extends Interceptor {
  final SharedPreferences _prefs;

  LocaleInterceptor(this._prefs);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Çağıran taraf açıkça bir dil belirttiyse ona dokunmuyoruz.
    if (!options.headers.containsKey('Accept-Language')) {
      options.headers['Accept-Language'] = LocaleResolver.resolveLanguageCode(
        saved: _prefs.getString(LocaleResolver.languageCodeKey),
      );
    }
    super.onRequest(options, handler);
  }
}
