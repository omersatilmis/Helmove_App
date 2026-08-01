/// Kullanıcıya gösterilebilir hata sınıfları.
///
/// Data/core katmanının [BuildContext]'i yoktur, bu yüzden metin değil kimlik
/// üretir; çeviri `AppErrorCodeL10n.text` ile UI'da yapılır.
///
/// Sunucudan gelen açıklama varsa o kullanılır (backend'in dili ayrı bir
/// konu); bu kodlar yalnızca sunucu bir şey söylemediğinde devreye girer.
enum AppErrorCode {
  /// Ağ yok / cihaz çevrimdışı.
  noConnection,

  /// Sunucuya ulaşılamıyor (DNS, bağlantı reddi).
  serverUnreachable,

  /// İstek zaman aşımına uğradı.
  timeout,

  /// İstek iptal edildi.
  cancelled,

  /// 400 / 422 — gönderilen veri geçersiz.
  invalidInput,

  /// 401 / 403 — oturum yok veya yetki yetersiz.
  unauthorized,

  /// 404 — kaynak yok.
  notFound,

  /// 5xx — sunucu tarafı hata.
  serverError,

  /// 409 — kaynak zaten var / çakışma (örn. sürüş zaten paylaşılmış).
  alreadyExists,

  /// Sınıflandırılamayan hata.
  unknown,
}
