/// Geçersiz navigasyon argümanının nedeni.
///
/// Args sınıfları saf model olduğu için (BuildContext'leri yok) metin değil
/// kimlik döndürürler; çeviri `NavigationGuardMixin` içinde yapılır.
enum NavigationArgsError {
  /// Grup/oturum kimliği eksik veya sıfır.
  invalidGroupOrSessionId,

  /// Davet bilgisi eksik.
  invalidInviteInfo,

  /// Sürüş/oturum kimliği eksik.
  invalidRideOrSessionId,
}

abstract class BaseNavigationArgs {
  const BaseNavigationArgs();

  /// Returns true if the arguments are valid and sufficient to build the page.
  bool get isValid;

  /// Doğrulama başarısızsa nedenin kimliği. Metin UI'da üretilir.
  NavigationArgsError? get error;
}
