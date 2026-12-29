import 'package:get_it/get_it.dart';

import '../../features/call/data/datasources/call_remote_data_source.dart';
import '../../features/call/data/repositories/call_repository_impl.dart';
import '../../features/call/domain/repositories/call_repository.dart';
import '../../features/call/domain/usecases/call_usecases.dart';
import '../../features/call/presentation/bloc/call_bloc.dart';
import '../../features/voice_session/data/api/voice_session_api.dart';
import '../../features/voice_session/data/datasources/voice_session_remote_data_source.dart';
import '../../features/voice_session/data/repositories/voice_session_repository_impl.dart';
import '../../features/voice_session/domain/repositories/voice_session_repository.dart';
import '../../features/voice_session/domain/usecases/accept_voice_session_invitation_usecase.dart';
import '../../features/voice_session/domain/usecases/create_voice_session_usecase.dart';
import '../../features/voice_session/domain/usecases/demote_participant_usecase.dart';
import '../../features/voice_session/domain/usecases/end_voice_session_usecase.dart';
import '../../features/voice_session/domain/usecases/get_my_voice_sessions_usecase.dart';
import '../../features/voice_session/domain/usecases/get_voice_session_details_usecase.dart';
import '../../features/voice_session/domain/usecases/invite_to_voice_session_usecase.dart';
import '../../features/voice_session/domain/usecases/join_voice_session_usecase.dart';
import '../../features/voice_session/domain/usecases/kick_participant_usecase.dart';
import '../../features/voice_session/domain/usecases/kick_user_usecase.dart';
import '../../features/voice_session/domain/usecases/leave_voice_session_usecase.dart';
import '../../features/voice_session/domain/usecases/mute_user_usecase.dart';
import '../../features/voice_session/domain/usecases/promote_participant_usecase.dart';
import '../../features/voice_session/domain/usecases/reject_voice_session_invitation_usecase.dart';
import '../../features/voice_session/domain/usecases/transfer_host_usecase.dart';
import '../../features/voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../l10n/app_localizations_en.dart';
import '../services/call_listener_service.dart';
import 'di_helpers.dart';

/// Voice Session API, repository, use cases and global `VoiceSessionBloc`.
void registerVoiceSessionDi(GetIt sl) {
  registerLazyIfAbsent(sl, () => VoiceSessionApi(sl()));
  registerLazyIfAbsent<VoiceSessionRemoteDataSource>(
    sl,
    () => VoiceSessionRemoteDataSourceImpl(sl<VoiceSessionApi>()),
  );
  registerLazyIfAbsent<VoiceSessionRepository>(
    sl,
    () => VoiceSessionRepositoryImpl(sl()),
  );

  // Use cases
  registerLazyIfAbsent(sl, () => CreateVoiceSessionUseCase(sl()));
  registerLazyIfAbsent(sl, () => JoinVoiceSessionUseCase(sl()));
  registerLazyIfAbsent(sl, () => LeaveVoiceSessionUseCase(sl()));
  registerLazyIfAbsent(sl, () => InviteToVoiceSessionUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetVoiceSessionDetailsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetMyVoiceSessionsUseCase(sl()));
  registerLazyIfAbsent(sl, () => AcceptVoiceSessionInvitationUseCase(sl()));
  registerLazyIfAbsent(sl, () => RejectVoiceSessionInvitationUseCase(sl()));
  registerLazyIfAbsent(sl, () => EndVoiceSessionUseCase(sl()));
  registerLazyIfAbsent(sl, () => KickUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => MuteUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => TransferHostUseCase(sl()));
  registerLazyIfAbsent(sl, () => PromoteParticipantUseCase(sl()));
  registerLazyIfAbsent(sl, () => DemoteParticipantUseCase(sl()));
  registerLazyIfAbsent(sl, () => KickParticipantUseCase(sl()));

  registerLazyIfAbsent(
    sl,
    () => VoiceSessionBloc(
      createVoiceSessionUseCase: sl(),
      joinVoiceSessionUseCase: sl(),
      leaveVoiceSessionUseCase: sl(),
      inviteToVoiceSessionUseCase: sl(),
      getVoiceSessionDetailsUseCase: sl(),
      getMyVoiceSessionsUseCase: sl(),
      getCurrentUserIdUseCase: sl(),
      acceptVoiceSessionInvitationUseCase: sl(),
      rejectVoiceSessionInvitationUseCase: sl(),
      endVoiceSessionUseCase: sl(),
      appSession: sl(),
      kickUserUseCase: sl(),
      muteUserUseCase: sl(),
      transferHostUseCase: sl(),
      signalRService: sl(),
      realtimeBus: sl(),
      refreshCoordinator: sl(),
      permissionsService: sl(),
      intercomEngine: sl(),
      callKitIncomingService: sl(),
      audioOrchestratorService: sl(),
      promoteParticipantUseCase: sl(),
      demoteParticipantUseCase: sl(),
      kickParticipantUseCase: sl(),
      l10n: AppLocalizationsEn(), // Placeholder during init
    ),
  );
}

/// Deferred DM 1:1 Call runtime dependencies (always P2P WebRTC).
void registerVoiceDeferredRuntimeDi(GetIt sl) {
  registerLazyIfAbsent(sl, () => CallListenerService());
  registerLazyIfAbsent<CallRemoteDataSource>(
    sl,
    () => CallRemoteDataSourceImpl(client: sl()),
  );
  registerLazyIfAbsent<CallRepository>(sl, () => CallRepositoryImpl(sl()));

  registerFactoryIfAbsent(sl, () => SendCallRequestUseCase(sl()));
  registerFactoryIfAbsent(sl, () => AcceptCallUseCase(sl()));
  registerFactoryIfAbsent(sl, () => RejectCallUseCase(sl()));
  registerFactoryIfAbsent(sl, () => EndCallUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetOnlineUsersUseCase(sl()));
  registerFactoryIfAbsent(sl, () => CheckUserOnlineStatusUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetPendingCallsUseCase(sl()));

  registerLazyIfAbsent(
    sl,
    () => CallBloc(
      signalRService: sl(),
      webRTCService: sl(),
      sendCallRequestUseCase: sl(),
      acceptCallUseCase: sl(),
      rejectCallUseCase: sl(),
      endCallUseCase: sl(),
      getPendingCallsUseCase: sl(),
      permissionsService: sl(),
      callKitIncomingService: sl(),
    ),
  );
}

void unregisterVoiceOnLogout(GetIt sl) {
  unregisterIfRegistered<VoiceSessionRemoteDataSource>(sl);
  unregisterIfRegistered<VoiceSessionRepository>(sl);
  unregisterIfRegistered<VoiceSessionApi>(sl);
}
