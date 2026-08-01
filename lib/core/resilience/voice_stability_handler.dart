import 'package:flutter/material.dart';
// ignore: unused_import
import 'package:go_router/go_router.dart';
import 'package:helmove/core/resilience/stability_handler.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_bloc.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_event.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

class VoiceStabilityHandler
    extends StabilityHandler<VoiceSessionBloc, VoiceSessionState> {
  VoiceStabilityHandler(super.bloc);

  String? _lastHandledError;

  @override
  void handleState(BuildContext context, VoiceSessionState state) {
    final l10n = AppLocalizations.of(context)!;

    // Reset dedup if we are back to a healthy state
    if (state.status != VoiceSessionStatus.error) {
      _lastHandledError = null;
    }

    if (state.status == VoiceSessionStatus.ended) {
      _handleExit(context, l10n.voiceSessionEnded);
    } else if (state.status == VoiceSessionStatus.preJoinError) {
      _handleExit(
        context,
        state.message ?? l10n.couldNotJoinSession,
        isError: true,
      );
    } else if (state.status == VoiceSessionStatus.kicked) {
      _handleExit(context, l10n.kickedFromVoiceSession, isError: true);
    } else if (state.status == VoiceSessionStatus.error) {
      final msg = state.message;

      // Mikrofon izni: oturumdan ATMA, yalnızca bildir. Karar metinden değil
      // errorKind'dan verilir — metin dile göre değiştiği için `contains`
      // kontrolü İngilizce'de tutmuyordu.
      if (state.errorKind == VoiceSessionErrorKind.micPermissionRequired) {
        final key = state.errorKind!.name;
        if (_lastHandledError != key) {
          showNotification(context, l10n.micPermissionRequired, isError: true);
          _lastHandledError = key;
          // Audio Prompt hook would go here
        }
        return; // Do NOT exit session
      }

      // Critical errors only — sunucudan gelen ham metinde HTTP kodu aranır.
      if (msg != null && (msg.contains("404") || msg.contains("403"))) {
        _handleExit(context, msg, isError: true);
      }
    }
  }

  void _handleExit(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    showNotification(context, message, isError: isError);

    bloc.add(const ClearSessionDataEvent());

    // NOTE: Voice limits generally don't force page redirects usually, unless specifically requested.
    // For now, we rely on SnackBar.
  }
}
