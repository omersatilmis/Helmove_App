import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../features/attendance_management/data/api/attendance_api.dart';
import '../../features/attendance_management/data/datasources/attendance_remote_data_source.dart';
import '../../features/attendance_management/data/repositories/attendance_repository_impl.dart';
import '../../features/attendance_management/domain/repositories/attendance_repository.dart';
import '../../features/attendance_management/domain/usecases/approve_participant_usecase.dart';
import '../../features/attendance_management/domain/usecases/get_participation_status_usecase.dart';
import '../../features/attendance_management/domain/usecases/get_ride_participants_usecase.dart';
import '../../features/attendance_management/domain/usecases/join_group_ride_usecase.dart';
import '../../features/attendance_management/domain/usecases/leave_group_ride_usecase.dart';
import '../../features/attendance_management/domain/usecases/reject_participant_usecase.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/group_ride/data/api/group_ride_api.dart';
import '../../features/group_ride/data/api/group_ride_chat_api.dart';
import '../../features/group_ride/data/api/group_ride_route_api.dart';
import '../../features/group_ride/data/datasources/group_ride_remote_data_source.dart';
import '../../features/group_ride/data/repositories/group_ride_repository_impl.dart';
import '../../features/group_ride/domain/repositories/group_ride_repository.dart';
import '../../features/group_ride/domain/usecases/create_group_ride_usecase.dart';
import '../../features/group_ride/domain/usecases/delete_group_ride_usecase.dart';
import '../../features/group_ride/domain/usecases/get_active_group_rides_usecase.dart';
import '../../features/group_ride/domain/usecases/get_group_ride_by_id_usecase.dart';
import '../../features/group_ride/domain/usecases/get_nearby_group_rides_usecase.dart';
import '../../features/group_ride/domain/usecases/search_group_rides_usecase.dart';
import '../../features/group_ride/domain/usecases/update_group_ride_usecase.dart';
import '../../features/group_ride/presentation/bloc/discover_rides/discover_rides_bloc.dart';
import '../../features/group_ride/presentation/bloc/group_ride_bloc.dart';
import '../../features/group_ride/presentation/bloc/ride_detail/ride_detail_bloc.dart';
import '../../features/group_ride/presentation/live_ride/live_ride_controller.dart';
import '../../features/live_share/data/api/live_share_api.dart';
import '../../features/live_share/presentation/controller/live_share_controller.dart';
import '../../features/map/config/mapbox_config.dart';
import '../../features/map/data/api/puck_skins_api.dart';
import '../../features/map/data/datasources/map_remote_data_source.dart';
import '../../features/map/data/repositories/map_repository_impl.dart';
import '../../features/map/data/repositories/puck_skin_repository_impl.dart';
import '../../features/map/domain/repositories/map_repository.dart';
import '../../features/map/domain/repositories/puck_skin_repository.dart';
import '../../features/map/domain/usecases/get_route_usecase.dart';
import '../../features/map/domain/usecases/reverse_geocode_usecase.dart';
import '../../features/map/domain/usecases/search_location_suggestions_usecase.dart';
import '../../features/map/domain/usecases/search_location_usecase.dart';
import '../../features/map/presentation/providers/map_bloc.dart';
import '../../features/my_routes/data/datasources/saved_route_local_datasource.dart';
import '../../features/my_routes/data/datasources/saved_route_remote_datasource.dart';
import '../../features/my_routes/data/repositories/saved_route_repository_impl.dart';
import '../../features/my_routes/domain/repositories/saved_route_repository.dart';
import '../../features/my_routes/presentation/providers/saved_route_provider.dart';
import '../../features/ride_history/data/api/rides_api.dart';
import '../../features/ride_history/data/repositories/ride_repository_impl.dart';
import '../../features/ride_history/data/services/ride_recording_service_impl.dart';
import '../../features/ride_history/domain/repositories/ride_repository.dart';
import '../../features/ride_history/domain/services/ride_recording_service.dart';
import '../../features/ride_history/presentation/providers/ride_history_provider.dart';
import '../../features/roaming/data/api/roaming_api.dart';
import '../../features/roaming/data/repositories/roaming_repository_impl.dart';
import '../../features/roaming/domain/repositories/roaming_repository.dart';
import '../../features/roaming/presentation/controller/roaming_controller.dart';
import '../../features/routes/data/api/routes_api.dart';
import '../../features/routes/data/repositories/routes_repository_impl.dart';
import '../../features/routes/domain/repositories/routes_repository.dart';
import '../../features/routes/presentation/bloc/route_detail/route_detail_bloc.dart';
import '../../features/routes/presentation/bloc/routes_feed/routes_feed_bloc.dart';
import '../../features/status_management/data/api/status_api.dart';
import '../../features/status_management/data/datasources/status_remote_data_source.dart';
import '../../features/status_management/data/repositories/status_repository_impl.dart';
import '../../features/status_management/domain/repositories/status_repository.dart';
import '../../features/status_management/domain/usecases/cancel_ride_usecase.dart';
import '../../features/status_management/domain/usecases/complete_ride_usecase.dart';
import '../../features/status_management/domain/usecases/postpone_ride_usecase.dart';
import '../../features/status_management/domain/usecases/start_ride_usecase.dart';
import '../config/env_config.dart';
import '../services/signalr_service.dart';
import 'di_helpers.dart';

/// Mapbox, Ride History, Saved Routes, Attendance, Status, Group Ride, Roaming
/// and Live Share dependencies required at startup.
void registerMapCoreDi(GetIt sl) {
  // Attendance (core dependency for GroupRideBloc)
  registerLazyIfAbsent(sl, () => AttendanceApi(sl()));
  registerLazyIfAbsent<AttendanceRemoteDataSource>(
    sl,
    () => AttendanceRemoteDataSourceImpl(sl<AttendanceApi>()),
  );
  registerLazyIfAbsent<AttendanceRepository>(
    sl,
    () => AttendanceRepositoryImpl(sl()),
  );

  // Status Management (core dependency for GroupRideBloc lifecycle)
  registerLazyIfAbsent(sl, () => StatusApi(sl()));
  registerLazyIfAbsent<StatusRemoteDataSource>(
    sl,
    () => StatusRemoteDataSourceImpl(sl()),
  );
  registerLazyIfAbsent<StatusRepository>(
    sl,
    () => StatusRepositoryImpl(sl()),
  );
  registerFactoryIfAbsent(sl, () => StartRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => CompleteRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => CancelRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => PostponeRideUseCase(sl()));

  // Map (Mapbox)
  const mapboxDioName = 'mapboxDio';
  if (!sl.isRegistered<Dio>(instanceName: mapboxDioName)) {
    sl.registerLazySingleton<Dio>(instanceName: mapboxDioName, () {
      final dio = Dio(
        BaseOptions(
          baseUrl: MapboxConfig.baseUrl,
          connectTimeout: EnvConfig.connectTimeout,
          receiveTimeout: EnvConfig.receiveTimeout,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          queryParameters: {'access_token': MapboxConfig.accessToken},
        ),
      );
      dio.interceptors.add(
        LogInterceptor(
          request: true,
          requestBody: true,
          responseBody: true,
          error: true,
        ),
      );
      return dio;
    });
  }
  registerLazyIfAbsent<MapRemoteDataSource>(
    sl,
    () => MapRemoteDataSourceImpl(dio: sl<Dio>(instanceName: mapboxDioName)),
  );
  registerLazyIfAbsent<MapRepository>(
    sl,
    () => MapRepositoryImpl(remoteDataSource: sl()),
  );
  registerLazyIfAbsent(sl, () => SearchLocationUseCase(sl()));
  registerLazyIfAbsent(sl, () => SearchLocationSuggestionsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetRouteUseCase(sl()));
  registerLazyIfAbsent(sl, () => ReverseGeocodeUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => MapBloc(
      searchLocation: sl(),
      searchSuggestions: sl(),
      getRoute: sl(),
      reverseGeocode: sl(),
      recordingService: sl(),
      rideRepository: sl(),
    ),
  );

  // Ride History
  registerLazyIfAbsent(sl, () => RidesApi(sl()));
  registerLazyIfAbsent<RideRepository>(sl, () => RideRepositoryImpl(sl()));
  registerLazyIfAbsent<RideRecordingService>(
    sl,
    () => RideRecordingServiceImpl(
      reverseGeocode: sl.isRegistered<ReverseGeocodeUseCase>()
          ? sl<ReverseGeocodeUseCase>()
          : null,
    ),
  );
  registerLazyIfAbsent(sl, () => RideHistoryProvider(sl()));

  // Saved Routes (My Routes)
  registerLazyIfAbsent(sl, () => SavedRouteLocalDatasource(sl()));
  registerLazyIfAbsent(sl, () => SavedRouteRemoteDatasource(sl()));
  registerLazyIfAbsent<SavedRouteRepository>(
    sl,
    () => SavedRouteRepositoryImpl(
      sl<SavedRouteRemoteDatasource>(),
      sl<SavedRouteLocalDatasource>(),
    ),
  );
  registerLazyIfAbsent(sl, () => SavedRouteProvider(sl()));

  // Group Ride
  registerLazyIfAbsent(sl, () => GroupRideApi(sl()));
  registerLazyIfAbsent(sl, () => GroupRideChatApi(sl()));
  registerLazyIfAbsent(sl, () => GroupRideRouteApi(sl()));
  registerLazyIfAbsent<GroupRideRemoteDataSource>(
    sl,
    () => GroupRideRemoteDataSourceImpl(sl<GroupRideApi>()),
  );
  registerLazyIfAbsent<GroupRideRepository>(
    sl,
    () => GroupRideRepositoryImpl(sl()),
  );
  registerLazyIfAbsent<LiveRideController>(
    sl,
    () => LiveRideController(
      sl<SignalRService>(),
      sl<AuthLocalDataSource>(),
      sl<GroupRideRepository>(),
    ),
  );

  // Roaming
  registerLazyIfAbsent(sl, () => RoamingApi(sl()));
  registerLazyIfAbsent<RoamingRepository>(
    sl,
    () => RoamingRepositoryImpl(sl<RoamingApi>()),
  );
  registerLazyIfAbsent<RoamingController>(
    sl,
    () => RoamingController(
      sl<SignalRService>(),
      sl<AuthLocalDataSource>(),
      sl<RoamingRepository>(),
      sl<LiveRideController>(),
    ),
  );

  // Live Share (premium)
  registerLazyIfAbsent(sl, () => LiveShareApi(sl()));
  registerLazyIfAbsent<LiveShareController>(
    sl,
    () => LiveShareController(sl<SignalRService>(), sl<LiveShareApi>()),
  );

  // Group Ride & Attendance use cases + blocs
  registerFactoryIfAbsent(sl, () => CreateGroupRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetActiveGroupRidesUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetGroupRideByIdUseCase(sl()));
  registerFactoryIfAbsent(sl, () => UpdateGroupRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => DeleteGroupRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => SearchGroupRidesUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetNearbyGroupRidesUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => DiscoverRidesBloc(
      searchGroupRides: sl(),
      getNearbyGroupRides: sl(),
    ),
  );
  registerFactoryIfAbsent(sl, () => LeaveGroupRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => JoinGroupRideUseCase(sl()));
  registerFactoryIfAbsent(sl, () => ApproveParticipantUseCase(sl()));
  registerFactoryIfAbsent(sl, () => RejectParticipantUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetRideParticipantsUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetParticipationStatusUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => RideDetailBloc(
      getGroupRideById: sl(),
      getParticipationStatus: sl(),
      getRideParticipants: sl(),
      joinGroupRide: sl(),
      leaveGroupRide: sl(),
      approveParticipant: sl(),
      rejectParticipant: sl(),
      getCurrentUserId: sl(),
    ),
  );
  // Routes (2nd bottom-bar tab — must be available from app launch so tapping
  // Rotalar before deferred DI finishes never throws inside BlocProvider).
  registerLazyIfAbsent(sl, () => RoutesApi(sl()));
  registerLazyIfAbsent<RoutesRepository>(
    sl,
    () => RoutesRepositoryImpl(sl<RoutesApi>()),
  );
  registerFactoryIfAbsent(sl, () => RoutesFeedBloc(sl<RoutesRepository>()));
  registerFactoryIfAbsent(sl, () => RouteDetailBloc(sl<RoutesRepository>()));

  registerFactoryIfAbsent(
    sl,
    () => GroupRideBloc(
      createGroupRideUseCase: sl(),
      deleteGroupRideUseCase: sl(),
      getActiveGroupRidesUseCase: sl(),
      leaveGroupRideUseCase: sl(),
      signalRService: sl(),
      realtimeBus: sl(),
      refreshCoordinator: sl(),
      updateGroupRideUseCase: sl(),
      getGroupRideByIdUseCase: sl(),
      getVoiceSessionDetailsUseCase: sl(),
      startRideUseCase: sl(),
      completeRideUseCase: sl(),
      cancelRideUseCase: sl(),
      postponeRideUseCase: sl(),
    ),
  );
}

/// Deferred Puck Skins catalog (Routes moved to registerMapCoreDi to prevent
/// GetIt not-registered errors when tapping the Rotalar tab right after launch).
void registerMapDeferredDi(GetIt sl) {
  registerLazyIfAbsent(sl, () => PuckSkinsApi(sl()));
  registerLazyIfAbsent<PuckSkinRepository>(
    sl,
    () => PuckSkinRepositoryImpl(sl<PuckSkinsApi>()),
  );
}

void unregisterMapOnLogout(GetIt sl) {
  // SavedRouteProvider & LiveShareController are bound via `.value` / `late final`
  // in UI trees — clear in-memory state instead of unregistering.
  if (sl.isRegistered<SavedRouteProvider>()) {
    sl<SavedRouteProvider>().clear();
  }
  if (sl.isRegistered<LiveShareController>()) {
    sl<LiveShareController>().clear();
  }

  unregisterIfRegistered<AttendanceRemoteDataSource>(sl);
  unregisterIfRegistered<AttendanceRepository>(sl);
  unregisterIfRegistered<AttendanceApi>(sl);
}
