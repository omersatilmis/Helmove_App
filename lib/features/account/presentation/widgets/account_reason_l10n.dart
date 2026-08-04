import 'package:helmove/l10n/app_localizations.dart';

import '../../data/models/account_status_model.dart';

/// Silme gerekçelerinin ekranda görünen karşılıkları.
///
/// Model katmanında tutulmuyor: `AccountDeletionReason` sunucuyla konuşan bir
/// tip; çeviri ise yalnızca sunum katmanının işi.
extension AccountDeletionReasonL10n on AccountDeletionReason {
  String label(AppLocalizations l10n) => switch (this) {
    AccountDeletionReason.notSpecified => l10n.accountReasonOther,
    AccountDeletionReason.noLongerUsing => l10n.accountReasonNoLongerUsing,
    AccountDeletionReason.usingAnotherApp => l10n.accountReasonUsingAnotherApp,
    AccountDeletionReason.missingFeatures => l10n.accountReasonMissingFeatures,
    AccountDeletionReason.technicalIssues => l10n.accountReasonTechnicalIssues,
    AccountDeletionReason.tooManyNotifications =>
      l10n.accountReasonTooManyNotifications,
    AccountDeletionReason.privacyConcerns => l10n.accountReasonPrivacyConcerns,
    AccountDeletionReason.tooExpensive => l10n.accountReasonTooExpensive,
    AccountDeletionReason.harassmentOrSafety =>
      l10n.accountReasonHarassmentOrSafety,
    AccountDeletionReason.other => l10n.accountReasonOther,
  };
}
