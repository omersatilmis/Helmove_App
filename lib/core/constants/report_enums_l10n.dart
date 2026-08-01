import 'package:helmove/core/constants/report_enums.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Rapor enum'larının ekran etiketleri.
///
/// Etiketler enum'da tutulmaz; sabitler dile bağımsız kalır, çeviri burada
/// yapılır.
extension ReportCategoryL10n on ReportCategory {
  String label(AppLocalizations l10n) => switch (this) {
    ReportCategory.spam => l10n.reportSpam,
    ReportCategory.harassment => l10n.reportHarassment,
    ReportCategory.inappropriateContent => l10n.reportInappropriate,
    ReportCategory.fakeAccount => l10n.reportFakeAccount,
    ReportCategory.violence => l10n.reportViolence,
    ReportCategory.hateSpeech => l10n.reportHateSpeech,
    ReportCategory.scam => l10n.reportScam,
    ReportCategory.copyrightViolation => l10n.reportCopyright,
    ReportCategory.other => l10n.other,
  };
}

extension ReportStatusL10n on ReportStatus {
  String label(AppLocalizations l10n) => switch (this) {
    ReportStatus.pending => l10n.reportStatusPending,
    ReportStatus.underReview => l10n.reportStatusUnderReview,
    ReportStatus.resolved => l10n.reportStatusResolved,
    ReportStatus.rejected => l10n.reportStatusRejected,
    ReportStatus.actionTaken => l10n.reportStatusActionTaken,
  };
}

extension ReportTargetTypeL10n on ReportTargetType {
  String label(AppLocalizations l10n) => switch (this) {
    ReportTargetType.user => l10n.user,
    ReportTargetType.content => l10n.reportTargetContent,
    ReportTargetType.comment => l10n.comment,
    ReportTargetType.groupRide => l10n.groupRide,
    ReportTargetType.message => l10n.reportTargetMessage,
  };
}
