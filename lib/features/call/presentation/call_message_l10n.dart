import 'package:helmove/features/call/presentation/bloc/call_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [CallMessageKind] → aktif dildeki metin.
///
/// [detail] varsa çeviriye gömülür (hata metni, sinyalleşme fazı gibi).
String callMessageText(
  CallMessageKind kind,
  AppLocalizations l10n, {
  String? detail,
}) {
  final d = detail ?? '';
  return switch (kind) {
    CallMessageKind.signalingFailed => l10n.callSignalFailed(d),
    CallMessageKind.permissionsNotGranted => l10n.callPermissionsNotGranted,
    CallMessageKind.startFailed => l10n.callStartFailed(d),
    CallMessageKind.connectionFailed => l10n.callConnectionFailed(d),
    CallMessageKind.sdpError => l10n.callSdpError(d),
    CallMessageKind.endedByYou => l10n.callEndedByYou,
    CallMessageKind.endedByRemote => l10n.callEndedByRemote,
  };
}

extension CallErrorL10n on CallError {
  /// Gösterilecek metin: uygulama kaynaklı [kind] varsa çevrilmiş hali,
  /// yoksa sunucudan gelen ham [message].
  String text(AppLocalizations l10n) => kind == null
      ? message
      : callMessageText(kind!, l10n, detail: detail);
}

extension CallEndedL10n on CallEnded {
  /// Gösterilecek gerekçe; hiçbiri yoksa null.
  String? reasonText(AppLocalizations l10n) =>
      kind == null ? reason : callMessageText(kind!, l10n);
}
