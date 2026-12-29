import 'package:get_it/get_it.dart';

/// Registers a lazy singleton only when [T] is not already registered.
void registerLazyIfAbsent<T extends Object>(
  GetIt sl,
  T Function() factoryFunc, {
  String? instanceName,
}) {
  if (!sl.isRegistered<T>(instanceName: instanceName)) {
    sl.registerLazySingleton<T>(factoryFunc, instanceName: instanceName);
  }
}

/// Registers a factory only when [T] is not already registered.
void registerFactoryIfAbsent<T extends Object>(
  GetIt sl,
  T Function() factoryFunc, {
  String? instanceName,
}) {
  if (!sl.isRegistered<T>(instanceName: instanceName)) {
    sl.registerFactory<T>(factoryFunc, instanceName: instanceName);
  }
}

/// Safely unregisters [T] if currently registered.
void unregisterIfRegistered<T extends Object>(
  GetIt sl, {
  String? instanceName,
}) {
  if (sl.isRegistered<T>(instanceName: instanceName)) {
    sl.unregister<T>(instanceName: instanceName);
  }
}
