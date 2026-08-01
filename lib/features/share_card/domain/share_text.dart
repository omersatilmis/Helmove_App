import 'package:helmove/l10n/app_localizations.dart';

import 'share_card_data.dart';

/// Dış paylaşımlarda kullanılan ortak metin — görselin yanına eklenen açıklama
/// ve "yalnızca metin paylaş" akışı aynı şablonu kullanır.
///
/// Daha önce `routes_page.dart` ve `route_detail_page.dart` içinde birebir
/// kopya olarak duruyordu; tek yer burası.
String buildRouteShareText({
  required String title,
  required String routeLabel,
  required String distanceText,
  required String durationText,
  required AppLocalizations l10n,
}) {
  final label = routeLabel.trim();
  return '$title${label.isEmpty ? '' : ' ($label)'} — '
      '$distanceText, $durationText. '
      '${l10n.discoverOnHelmove}';
}

/// [buildRouteShareText]'in kart verisinden türeyen kısayolu.
String shareTextFromCardData(ShareCardData data, AppLocalizations l10n) =>
    buildRouteShareText(
      title: data.title,
      routeLabel: data.routeLabel,
      distanceText: formatCardDistance(data.distanceKm),
      durationText: formatCardDuration(data.durationSeconds, l10n),
      l10n: l10n,
    );
