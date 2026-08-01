import 'package:helmove/features/content/posts/domain/entities/feed_scope.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [FeedScope] filtre çipinin ekran etiketi.
///
/// Etiket enum'da tutulmaz; `wireValue` backend sözleşmesi olarak dile
/// bağımsız kalır, çeviri burada yapılır.
extension FeedScopeL10n on FeedScope {
  String label(AppLocalizations l10n) => switch (this) {
    FeedScope.global => l10n.feedScopeGlobal,
    FeedScope.country => l10n.feedScopeCountry,
    FeedScope.friends => l10n.feedScopeFriends,
    FeedScope.mine => l10n.feedScopeMine,
  };
}
