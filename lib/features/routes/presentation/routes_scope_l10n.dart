import 'package:helmove/features/content/posts/domain/entities/feed_scope.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Rotalar feed'indeki kapsam çipinin ekran etiketi.
///
/// [FeedScope] anasayfa feed'iyle paylaşılır (wire sözleşmesi aynı), ama etiket
/// farklıdır: `mine` burada "Rotalarım" olur. Metot adı `label` DEĞİL — iki
/// extension aynı dosyada import edilirse çakışmasın diye `routesLabel`.
extension RoutesScopeL10n on FeedScope {
  String routesLabel(AppLocalizations l10n) => switch (this) {
    FeedScope.global => l10n.feedScopeGlobal,
    FeedScope.country => l10n.feedScopeCountry,
    FeedScope.friends => l10n.feedScopeFriends,
    FeedScope.mine => l10n.routesScopeMine,
  };
}
