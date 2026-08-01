import 'package:helmove/core/services/connectivity_watcher_service.dart';
import 'package:helmove/l10n/app_localizations.dart';

extension ConnectionStatusL10n on ConnectionStatus {
  /// Banner'da gösterilecek metin; [ConnectionStatusKind.none] için boş.
  String message(AppLocalizations l10n) => switch (kind) {
    ConnectionStatusKind.none => '',
    ConnectionStatusKind.internetLost => l10n.connectionLost,
    ConnectionStatusKind.serverReconnecting => l10n.serverReconnecting,
    ConnectionStatusKind.serverLost => l10n.serverConnectionLost,
    ConnectionStatusKind.voiceConnecting => l10n.voiceEngineConnecting,
    ConnectionStatusKind.voiceLost => l10n.voiceConnectionLost,
  };
}
