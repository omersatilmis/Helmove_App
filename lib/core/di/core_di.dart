import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/intercom/data/intercom_engine_impl.dart';
import '../../features/intercom/domain/intercom_engine.dart';
import '../../features/presence/services/presence_controller.dart';
import '../localization/language_provider.dart';
import '../network/auth_bootstrap_gate.dart';
import '../services/app_session.dart';
import '../services/audio_orchestrator_service.dart';
import '../services/call_listener_service.dart';
import '../services/callkit_incoming_service.dart';
import '../services/communication_realtime_bus.dart';
import '../services/communication_refresh_coordinator.dart';
import '../services/connectivity_watcher_service.dart';
import '../services/home_bootstrap_service.dart';
import '../services/home_summary_service.dart';
import '../services/livekit_api.dart';
import '../services/livekit_room_service.dart';
import '../services/message_signalr_service.dart';
import '../services/notification_service.dart';
import '../services/permissions_service.dart';
import '../services/real_time_service.dart';
import '../services/signalr_service.dart';
import '../services/sos_alert_listener_service.dart';
import '../services/webrtc_service.dart';
import '../theme/theme_provider.dart';
import 'di_helpers.dart';

/// Ensures secure storage and local auth data source exist (also called after
/// `resetOnLogout`, which unregisters `AuthLocalDataSource`).
void registerCoreAuthStorage(GetIt sl) {
  registerLazyIfAbsent<FlutterSecureStorage>(
    sl,
    () => const FlutterSecureStorage(),
  );
  registerLazyIfAbsent<AuthLocalDataSource>(
    sl,
    () => AuthLocalDataSourceImpl(
      sharedPreferences: sl(),
      secureStorage: sl(),
    ),
  );
}

/// Core session, storage, realtime, audio and transport services.
///
/// NOTE: `WebRTCService` is intentionally registered as a **factory** so
/// DM 1:1 calls (`CallBloc`) and 2-person group P2P (`IntercomEngineImpl`)
/// never collide on a shared instance.
void registerCoreServicesDi(GetIt sl) {
  registerLazyIfAbsent(sl, () => AppSession());
  registerLazyIfAbsent(sl, () => AuthBootstrapGate());
  registerCoreAuthStorage(sl);

  sl.registerLazySingleton(
    () => SignalRService(sl<AuthLocalDataSource>(), sl<Dio>()),
  );
  registerLazyIfAbsent(sl, () => AudioOrchestratorService());
  registerLazyIfAbsent(sl, () => PermissionsService());
  registerFactoryIfAbsent(sl, () => WebRTCService());
  registerLazyIfAbsent(sl, () => LiveKitApi(sl<Dio>()));
  registerLazyIfAbsent(sl, () => LiveKitRoomService());
  registerLazyIfAbsent<IntercomEngine>(
    sl,
    () => IntercomEngineImpl(
      signalRService: sl(),
      webRTCService: sl(),
      liveKitApi: sl(),
      liveKitRoomService: sl(),
      permissionsService: sl(),
      audioOrchestratorService: sl(),
      appSession: sl(),
    ),
  );
  registerLazyIfAbsent<ConnectivityWatcherService>(
    sl,
    () => ConnectivityWatcherService(
      sl<SignalRService>(),
      sl<LiveKitRoomService>(),
    ),
  );
  sl.registerLazySingleton(
    () => RealtimeStateCoordinator(signalRService: sl<SignalRService>()),
  );
  sl.registerLazySingleton(
    () => CommunicationRealtimeBus(sl<RealtimeStateCoordinator>()),
  );
  sl.registerLazySingleton(
    () => CommunicationRefreshCoordinator(sl<RealtimeStateCoordinator>()),
  );
  sl.registerLazySingleton(
    () => RealTimeService(sl<AppSession>(), sl<SignalRService>()),
  );
  sl.registerLazySingleton(() => HomeBootstrapService(sl()));
  sl.registerLazySingleton(() => HomeSummaryService(sl()));
  sl.registerLazySingleton(
    () => MessageSignalRService(sl<AuthLocalDataSource>()),
  );
  sl.registerLazySingleton(
    () => PresenceController(
      signalRService: sl<MessageSignalRService>(),
      dio: sl<Dio>(),
    ),
  );
  registerLazyIfAbsent<CallListenerService>(sl, () => CallListenerService());
  registerLazyIfAbsent<CallKitIncomingService>(
    sl,
    () => CallKitIncomingService(),
  );
  registerLazyIfAbsent<SosAlertListenerService>(
    sl,
    () => SosAlertListenerService(sl<SignalRService>()),
  );
  sl.registerLazySingleton(() => NotificationService(sl(), sl(), sl()));
}

void registerCoreUiProvidersDi(GetIt sl) {
  sl.registerLazySingleton(() => ThemeProvider());
  sl.registerLazySingleton(() => LanguageProvider());
}
