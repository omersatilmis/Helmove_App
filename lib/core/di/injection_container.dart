import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/intercom/domain/intercom_engine.dart';
import '../../features/presence/services/presence_controller.dart';
import '../network/network_module.dart';
import '../services/app_session.dart';
import '../services/call_listener_service.dart';
import '../services/connectivity_watcher_service.dart';
import '../services/real_time_service.dart';
import '../services/sos_alert_listener_service.dart';
import '../services/subscription_service.dart';
import 'auth_di.dart';
import 'core_di.dart';
import 'map_di.dart';
import 'social_di.dart';
import 'voice_di.dart';

final sl = GetIt.instance;

bool _coreInitialized = false;
Completer<void>? _coreInitCompleter;
bool _deferredFeaturesInitialized = false;
Completer<void>? _deferredFeaturesInitCompleter;
bool _communicationRuntimeStarted = false;
Completer<void>? _communicationRuntimeStartCompleter;

void _logInitProfile(String phase, Stopwatch stopwatch) {
  if (kReleaseMode) {
    return;
  }
  debugPrint('[DI][PROFILE] $phase ${stopwatch.elapsedMilliseconds}ms');
  stopwatch
    ..reset()
    ..start();
}

void setup() {
  sl.allowReassignment = true;
}

void _registerFeatureSingletons() {
  registerCoreAuthStorage(sl);
  registerAuthCoreDi(sl);
  registerAuthDeferredDi(sl);
  registerVoiceSessionDi(sl);
  registerMapCoreDi(sl);
  registerMapDeferredDi(sl);
  registerSocialCoreDi(sl);
  registerSocialDeferredDi(sl);
}

Future<void> initCore() async {
  if (_coreInitialized) {
    return;
  }
  if (_coreInitCompleter != null) {
    return _coreInitCompleter!.future;
  }

  final completer = Completer<void>();
  _coreInitCompleter = completer;
  try {
    final stopwatch = Stopwatch()..start();
    setup();

    final sharedPreferences = await SharedPreferences.getInstance();
    if (!sl.isRegistered<SharedPreferences>()) {
      sl.registerLazySingleton(() => sharedPreferences);
    }
    _logInitProfile('SharedPreferences', stopwatch);

    // Core session, storage, auth local data source
    registerCoreServicesDi(sl);
    _logInitProfile('AuthLocalDataSource & core prep', stopwatch);

    if (!sl.isRegistered<Dio>()) {
      final dio = await NetworkModule.provideDio(
        sl(),
        authBootstrapGate: sl(),
        onAuthInvalidated: _handleAuthInvalidationFromInterceptor,
        onTokenRefreshed: _handleTokenRefreshedFromInterceptor,
      );
      sl.registerSingleton<Dio>(dio);
    }
    _logInitProfile('NetworkModule.provideDio', stopwatch);

    // Subscription (RevenueCat) initialization
    if (!sl.isRegistered<SubscriptionService>()) {
      final subscriptionService = SubscriptionServiceImpl(
        sl<Dio>(),
        sl(),
        sl<AppSession>(),
      );
      sl.registerLazySingleton<SubscriptionService>(() => subscriptionService);
      await subscriptionService.initialize();
    }

    // Core feature modules required from app launch
    registerAuthCoreDi(sl);
    registerVoiceSessionDi(sl);
    registerMapCoreDi(sl);
    registerSocialCoreDi(sl);
    _logInitProfile('registerCoreFeatureModules', stopwatch);

    // Root ChangeNotifier providers (registered in GetIt, mounted via .value)
    registerAuthRootProvidersDi(sl);
    registerCoreUiProvidersDi(sl);
    _logInitProfile('Root provider registrations', stopwatch);

    _coreInitialized = true;
    completer.complete();
  } catch (e, st) {
    completer.completeError(e, st);
    rethrow;
  } finally {
    _coreInitCompleter = null;
  }
}

Future<void> initDeferredFeatures() async {
  if (_deferredFeaturesInitialized) {
    return;
  }
  if (_deferredFeaturesInitCompleter != null) {
    return _deferredFeaturesInitCompleter!.future;
  }

  final completer = Completer<void>();
  _deferredFeaturesInitCompleter = completer;
  try {
    final stopwatch = Stopwatch()..start();
    _registerFeatureSingletons();
    _logInitProfile('registerFeatureSingletons(deferred)', stopwatch);
    registerVoiceDeferredRuntimeDi(sl);
    _logInitProfile('registerDeferredRuntimeSingletons', stopwatch);
    _deferredFeaturesInitialized = true;
    completer.complete();
  } catch (e, st) {
    completer.completeError(e, st);
    rethrow;
  } finally {
    _deferredFeaturesInitCompleter = null;
  }
}

Future<void> ensureCommunicationRuntimeStarted() async {
  await initDeferredFeatures();

  if (_communicationRuntimeStarted) {
    return;
  }
  if (_communicationRuntimeStartCompleter != null) {
    return _communicationRuntimeStartCompleter!.future;
  }

  final completer = Completer<void>();
  _communicationRuntimeStartCompleter = completer;
  try {
    sl<RealTimeService>().start();
    sl<CallListenerService>().start();
    sl<SosAlertListenerService>().start();
    await sl<IntercomEngine>().start();
    // Presence: SignalR bağlantısı kurulunca heartbeat'i başlat.
    sl<PresenceController>().initialize();
    _communicationRuntimeStarted = true;
    completer.complete();
  } catch (e, st) {
    completer.completeError(e, st);
    rethrow;
  } finally {
    _communicationRuntimeStartCompleter = null;
  }
}

/// Logout'ta çağrılır: runtime servislerini durdurur ve bayrağı sıfırlar;
/// aksi halde token temizlendikten sonra timer/listener'lar 401 yağmuruna
/// yol açar ve sonraki login'de servisler yeniden başlamaz.
Future<void> stopCommunicationRuntime() async {
  try {
    if (sl.isRegistered<ConnectivityWatcherService>()) {
      sl<ConnectivityWatcherService>().resetForLogout();
    }
  } catch (e) {
    debugPrint('stopCommunicationRuntime connectivity: $e');
  }
  try {
    if (sl.isRegistered<PresenceController>()) {
      sl<PresenceController>().stop();
    }
  } catch (e) {
    debugPrint('stopCommunicationRuntime presence: $e');
  }
  try {
    if (sl.isRegistered<CallListenerService>()) {
      sl<CallListenerService>().dispose();
    }
  } catch (e) {
    debugPrint('stopCommunicationRuntime call: $e');
  }
  try {
    if (sl.isRegistered<SosAlertListenerService>()) {
      await sl<SosAlertListenerService>().dispose();
    }
  } catch (e) {
    debugPrint('stopCommunicationRuntime sos: $e');
  }
  try {
    if (sl.isRegistered<IntercomEngine>()) {
      await sl<IntercomEngine>().stop();
    }
  } catch (e) {
    debugPrint('stopCommunicationRuntime intercom: $e');
  }
  try {
    if (sl.isRegistered<RealTimeService>()) {
      await sl<RealTimeService>().stop();
    }
  } catch (e) {
    debugPrint('stopCommunicationRuntime realtime: $e');
  }
  _communicationRuntimeStarted = false;
}

Future<void> _handleAuthInvalidationFromInterceptor() async {
  try {
    await stopCommunicationRuntime();
  } catch (e) {
    debugPrint('Auth invalidation runtime stop error: $e');
  }
  try {
    if (sl.isRegistered<AppSession>()) {
      sl<AppSession>().clearSession();
    }
  } catch (e) {
    debugPrint('Auth invalidation handler error: $e');
  }
}

Future<void> _handleTokenRefreshedFromInterceptor(String token) async {
  try {
    if (sl.isRegistered<AppSession>()) {
      sl<AppSession>().updateToken(token);
    }
  } catch (e) {
    debugPrint('Token refresh handler error: $e');
  }
}

/// Logout sırasında çağrılır: runtime durdurulur, kullanıcı önbellekleri ve
/// ilgili feature singleton'ları temizlenip yeniden kaydedilir.
Future<void> resetOnLogout() async {
  await stopCommunicationRuntime();

  if (sl.isRegistered<AppSession>()) {
    sl<AppSession>().clearSession();
  }

  unregisterSocialOnLogout(sl);

  try {
    if (sl.isRegistered<SharedPreferences>()) {
      await sl<SharedPreferences>().clear();
      debugPrint('SharedPreferences cleared.');
    }
  } catch (e) {
    debugPrint('Error clearing SharedPreferences: $e');
  }

  unregisterAuthOnLogout(sl);
  unregisterMapOnLogout(sl);
  unregisterVoiceOnLogout(sl);

  _registerFeatureSingletons();
  debugPrint('resetOnLogout completed. Dio and Features reset.');
}

Future<void> init() async {
  await initCore();
}
