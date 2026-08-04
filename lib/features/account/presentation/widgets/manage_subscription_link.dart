import 'package:flutter/foundation.dart';
import 'package:helmove/core/utils/app_logger.dart';
import 'package:url_launcher/url_launcher.dart';

/// Mağazanın abonelik yönetim sayfası.
///
/// App Store / Play aboneliği sunucudan iptal EDİLEMEZ — hesabı silmek
/// ödemeyi durdurmaz. Kullanıcıyı iptal edebileceği tek yere yönlendiriyoruz.
const _iosSubscriptionsUrl = 'https://apps.apple.com/account/subscriptions';
const _androidSubscriptionsUrl =
    'https://play.google.com/store/account/subscriptions';

/// Platformun abonelik ayarlarını açar. Açılamazsa sessizce loglar —
/// bu bir yardımcı bağlantı, akışı kesmemeli.
Future<void> openStoreSubscriptions() async {
  final url = defaultTargetPlatform == TargetPlatform.iOS
      ? _iosSubscriptionsUrl
      : _androidSubscriptionsUrl;

  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (e) {
    AppLogger.warning('Abonelik sayfası açılamadı: $e');
  }
}
