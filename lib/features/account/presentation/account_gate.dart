import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/utils/app_logger.dart';

import '../data/api/account_api.dart';

/// Girişten sonra hesabın donmuş ya da silinmek üzere olup olmadığına bakar.
///
/// Donmuş bir hesap uygulamaya girmemeli: kullanıcı önce
/// `/account-restore` ekranında ne olduğunu görmeli ve karar vermeli.
///
/// <b>Hata akışı bilinçli olarak engellemiyor.</b> Bu kontrol giriş yolunun
/// üstünde duruyor; ağ hatası yüzünden kimsenin uygulamaya girememesi,
/// donmuş bir hesabın bir kez içeri girmesinden çok daha kötü bir sonuç.
Future<bool> accountNeedsRestore() async {
  try {
    final status = await sl<AccountApi>().getStatus();
    return status != null && !status.isHealthy;
  } catch (e) {
    AppLogger.warning('Hesap durumu okunamadı, giriş akışı sürdürülüyor: $e');
    return false;
  }
}
