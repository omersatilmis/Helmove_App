import 'package:get_it/get_it.dart';

import '../../features/account/data/api/account_api.dart';
import '../../features/auth/data/api/auth_api.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/get_current_user_id_use_case.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/help/data/api/help_api.dart';
import '../../features/help/data/datasources/help_remote_data_source.dart';
import '../../features/help/data/repositories/help_repository_impl.dart';
import '../../features/help/domain/repositories/help_repository.dart';
import '../../features/help/domain/usecases/create_report_usecase.dart';
import '../../features/help/domain/usecases/send_feedback_usecase.dart'
    as help_feedback;
import '../../features/help/presentation/bloc/help_bloc.dart';
import '../../features/onboarding/data/api/onboarding_api.dart';
import '../../features/onboarding/data/repositories/onboarding_repository_impl.dart';
import '../../features/onboarding/domain/repositories/onboarding_repository.dart';
import '../../features/onboarding/presentation/bloc/onboarding_bloc.dart';
import '../../features/plan/data/datasources/subscription_remote_data_source.dart';
import '../../features/plan/data/repositories/subscription_repository_impl.dart';
import '../../features/plan/domain/repositories/subscription_repository.dart';
import '../../features/plan/domain/usecases/get_plans_usecase.dart';
import '../../features/plan/domain/usecases/subscribe_usecase.dart';
import '../../features/plan/presentation/bloc/subscription_bloc.dart';
import '../../features/profile/data/api/profile_api.dart';
import '../../features/profile/data/datasources/profile_remote_data_source.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/presentation/providers/profile_provider.dart';
import '../../features/settings/data/datasources/settings_remote_data_source.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/domain/usecases/get_audio_settings_usecase.dart';
import '../../features/settings/domain/usecases/get_network_settings_usecase.dart';
import '../../features/settings/domain/usecases/update_audio_usecase.dart';
import '../../features/settings/domain/usecases/update_map_usecase.dart';
import '../../features/settings/domain/usecases/update_network_usecase.dart';
import '../../features/settings/domain/usecases/update_privacy_usecase.dart';
import '../../features/settings/domain/usecases/update_units_usecase.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../services/app_session.dart';
import '../services/notification_service.dart';
import 'di_helpers.dart';

/// Auth, Account, Profile and Settings (needed from app launch).
void registerAuthCoreDi(GetIt sl) {
  // Auth
  registerLazyIfAbsent(sl, () => AuthApi(sl()));
  registerLazyIfAbsent<AuthRemoteDataSource>(
    sl,
    () => AuthRemoteDataSourceImpl(api: sl()),
  );
  registerLazyIfAbsent<AuthRepository>(
    sl,
    () => AuthRepositoryImpl(sl(), sl()),
  );

  // Account lifecycle (freeze / delete / restore) — queried immediately on login.
  registerLazyIfAbsent(sl, () => AccountApi(sl()));
  registerLazyIfAbsent(
    sl,
    () => GetCurrentUserIdUseCase(appSession: sl(), authRepository: sl()),
  );

  // Profile
  registerLazyIfAbsent(sl, () => ProfileApi(sl()));
  registerLazyIfAbsent<ProfileRemoteDataSource>(
    sl,
    () => ProfileRemoteDataSourceImpl(api: sl()),
  );
  registerLazyIfAbsent<ProfileRepository>(
    sl,
    () => ProfileRepositoryImpl(sl()),
  );

  // Onboarding (fresh installs route to /onboarding before deferred DI runs).
  registerLazyIfAbsent(sl, () => OnboardingApi(sl()));
  registerLazyIfAbsent<OnboardingRepository>(
    sl,
    () => OnboardingRepositoryImpl(sl<OnboardingApi>()),
  );
  registerFactoryIfAbsent(sl, () => OnboardingBloc(sl<OnboardingRepository>()));

  // Settings (Drawer > Settings can open before deferred init runs).
  registerLazyIfAbsent<SettingsRemoteDataSource>(
    sl,
    () => SettingsRemoteDataSourceImpl(client: sl()),
  );
  registerLazyIfAbsent<SettingsRepository>(
    sl,
    () => SettingsRepositoryImpl(remoteDataSource: sl(), intercomEngine: sl()),
  );
  registerLazyIfAbsent(sl, () => UpdatePrivacyUseCase(sl()));
  registerLazyIfAbsent(sl, () => UpdateUnitsUseCase(sl()));
  registerLazyIfAbsent(sl, () => UpdateMapUseCase(sl()));
  registerLazyIfAbsent(sl, () => UpdateAudioUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetAudioSettingsUseCase(sl()));
  registerLazyIfAbsent(sl, () => UpdateNetworkUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetNetworkSettingsUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => SettingsBloc(
      updatePrivacy: sl(),
      updateUnits: sl(),
      updateMap: sl(),
      getAudioSettings: sl(),
      updateAudio: sl(),
      getNetworkSettings: sl(),
      updateNetwork: sl(),
    ),
  );
}

void registerAuthRootProvidersDi(GetIt sl) {
  sl.registerLazySingleton(
    () => AuthProvider(
      sl<AuthRepository>(),
      sl<ProfileRepository>(),
      sl<NotificationService>(),
      sl<AppSession>(),
    ),
  );
  sl.registerLazySingleton(
    () => ProfileProvider(sl<ProfileRepository>(), sl<AppSession>()),
  );
}

/// Deferred Auth-adjacent features: Help, Onboarding and Subscription/Plan.
void registerAuthDeferredDi(GetIt sl) {
  // Help
  registerLazyIfAbsent(sl, () => HelpApi(sl()));
  registerLazyIfAbsent<HelpRemoteDataSource>(
    sl,
    () => HelpRemoteDataSourceImpl(api: sl()),
  );
  registerLazyIfAbsent<HelpRepository>(
    sl,
    () => HelpRepositoryImpl(remoteDataSource: sl()),
  );
  registerLazyIfAbsent(sl, () => CreateReportUseCase(sl()));
  registerLazyIfAbsent(sl, () => help_feedback.SendFeedbackUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => HelpBloc(
      createReportUseCase: sl(),
      sendFeedbackUseCase: sl<help_feedback.SendFeedbackUseCase>(),
    ),
  );

  // Subscription / Plan
  registerLazyIfAbsent<SubscriptionRemoteDataSource>(
    sl,
    () => SubscriptionRemoteDataSourceImpl(client: sl()),
  );
  registerLazyIfAbsent<SubscriptionRepository>(
    sl,
    () => SubscriptionRepositoryImpl(remoteDataSource: sl()),
  );
  registerLazyIfAbsent(sl, () => GetPlansUseCase(sl()));
  registerLazyIfAbsent(sl, () => SubscribeUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => SubscriptionBloc(
      getPlans: sl(),
      subscribe: sl(),
      subscriptionService: sl(),
    ),
  );
}

void unregisterAuthOnLogout(GetIt sl) {
  unregisterIfRegistered<AuthRemoteDataSource>(sl);
  unregisterIfRegistered<AuthLocalDataSource>(sl);
  unregisterIfRegistered<AuthRepository>(sl);
  unregisterIfRegistered<AuthApi>(sl);

  unregisterIfRegistered<ProfileRemoteDataSource>(sl);
  unregisterIfRegistered<ProfileRepository>(sl);
  unregisterIfRegistered<ProfileApi>(sl);
}
