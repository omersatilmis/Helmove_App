import 'package:helmove/features/voice_session/presentation/bloc/voice_session_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

extension VoiceSessionMessageL10n on VoiceSessionState {
  /// Kullanıcıya gösterilecek metin.
  ///
  /// Uygulama kaynaklı bildirim ([errorKind]) varsa çevrilmiş hali, yoksa
  /// sunucudan gelen ham metin ([message]) kullanılır. İkisi de boşsa null
  /// döner ve çağıran taraf hiçbir şey göstermez.
  String? messageText(AppLocalizations l10n) => switch (errorKind) {
    VoiceSessionErrorKind.micPermissionRequired => l10n.micPermissionRequired,
    VoiceSessionErrorKind.removedFromSession => l10n.removedFromSession,
    VoiceSessionErrorKind.groupGoneSafeExit => l10n.groupGoneSafeExit,
    VoiceSessionErrorKind.inviteAcceptFailed => l10n.inviteAcceptError(
      message ?? '',
    ),
    VoiceSessionErrorKind.voiceConnectionLost => l10n.voiceConnectionLost,
    null => message,
  };
}
