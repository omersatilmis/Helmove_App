import 'package:helmove/features/group_ride/presentation/bloc/ride_detail/ride_detail_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

extension RideDetailFeedbackL10n on RideDetailState {
  /// Snackbar'da gösterilecek metin.
  ///
  /// Uygulama kaynaklı geri bildirim ([feedback]) varsa çevrilmiş hali,
  /// yoksa sunucudan gelen ham metin ([feedbackMessage]) kullanılır.
  /// İkisi de boşsa null döner ve snackbar gösterilmez.
  String? feedbackText(AppLocalizations l10n) => switch (feedback) {
    RideDetailFeedback.joinRequestSent => l10n.joinRequestSent,
    RideDetailFeedback.leftRide => l10n.leftRide,
    RideDetailFeedback.participantApproved => l10n.participantApproved,
    RideDetailFeedback.participantRejected => l10n.participantRejected,
    null => feedbackMessage,
  };

  /// Snackbar tetiklenmeli mi — iki kaynaktan biri dolu olmalı.
  bool get hasFeedback => feedback != null || feedbackMessage != null;
}
