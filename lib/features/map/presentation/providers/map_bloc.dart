import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:rxdart/rxdart.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/route_entity.dart';
import '../../domain/usecases/get_route_usecase.dart';
import '../../domain/usecases/search_location_usecase.dart';
import '../../domain/usecases/search_location_suggestions_usecase.dart';
import '../../domain/usecases/reverse_geocode_usecase.dart';
import '../../data/errors/mapbox_exception.dart';
import '../../../ride_history/domain/entities/ride_entity.dart';
import '../../../ride_history/domain/repositories/ride_repository.dart';
import '../../../ride_history/domain/services/ride_recording_service.dart';
import 'map_event.dart';
import 'map_location_helper.dart';
import 'map_state.dart';
import '../../../../core/utils/navigation_mode_notifier.dart';
import '../../../../core/utils/route_geometry.dart';

export 'map_state.dart';

part 'map_search_handlers.dart';
part 'map_navigation_handlers.dart';

class MapBloc extends Bloc<MapEvent, MapState> {
  static const String _errorSearchFailedKey = 'map_error_search_failed';
  static const String _errorLocationNotFoundKey =
      'map_error_location_not_found';
  static const String _errorConfigurationKey = 'map_error_configuration';
  static const String _errorUnauthorizedKey = 'map_error_unauthorized';
  static const String _errorRateLimitedKey = 'map_error_rate_limited';
  static const String _errorNetworkKey = 'map_error_network';
  static const String _errorInvalidResponseKey = 'map_error_invalid_response';
  static const String _errorUnknownKey = 'map_error_unknown';
  static const String _errorSelectStartEndKey = 'map_error_select_start_end';
  static const String _errorSuggestionsFailedKey =
      'map_error_suggestions_failed';
  static const String _errorRouteFetchFailedKey =
      'map_error_route_fetch_failed';
  static const String _errorRouteNotFoundKey = 'map_error_route_not_found';
  static const String _errorCreateRouteFirstKey =
      'map_error_create_route_first';
  static const String _errorLocationUnavailableKey =
      'map_error_location_unavailable';

  final SearchLocationUseCase _searchLocation;
  final SearchLocationSuggestionsUseCase _searchSuggestions;
  final GetRouteUseCase _getRoute;
  final ReverseGeocodeUseCase _reverseGeocode;
  final RideRecordingService _recordingService;
  final RideRepository _rideRepository;

  StreamSubscription<RidePoint>? _gpsSub;

  // Off-route watch state (map_navigation_handlers.dart).
  int _offRouteTicks = 0;
  double? _lastOffRouteDistance;
  DateTime? _lastRerouteAt;
  bool _rerouteInFlight = false;

  Stream<RidePoint> get recordingStream => _recordingService.pointStream;

  MapBloc({
    required SearchLocationUseCase searchLocation,
    required SearchLocationSuggestionsUseCase searchSuggestions,
    required GetRouteUseCase getRoute,
    required ReverseGeocodeUseCase reverseGeocode,
    required RideRecordingService recordingService,
    required RideRepository rideRepository,
  }) : _searchLocation = searchLocation,
       _searchSuggestions = searchSuggestions,
       _getRoute = getRoute,
       _reverseGeocode = reverseGeocode,
       _recordingService = recordingService,
       _rideRepository = rideRepository,
       super(const MapState()) {
    on<MapSearchLocationRequested>(_onSearchLocationRequested);
    on<MapSearchQueryChanged>(
      _onSearchQueryChanged,
      transformer: _debounceSearch(),
    );
    on<MapSearchSuggestionsRequested>(_onSearchSuggestionsRequested);
    on<MapSearchSuggestionSelected>(_onSearchSuggestionSelected);
    on<MapSearchFiltersUpdated>(_onSearchFiltersUpdated);
    on<MapSearchFieldCleared>(_onSearchFieldCleared);
    on<MapRouteRequested>(_onRouteRequested);
    on<MapSharedRouteLoaded>(_onSharedRouteLoaded);
    on<MapPointSelectedFromMap>(_onPointSelectedFromMap);
    on<MapRouteSelectionChanged>(_onRouteSelectionChanged);
    on<MapRouteStepSelected>(_onRouteStepSelected);
    on<MapRoutePoisUpdated>(_onRoutePoisUpdated);
    on<MapRoutePoiSelected>(_onRoutePoiSelected);
    on<MapClearRoutingRequested>(_onClearRoutingRequested);
    on<MapCameraMoved>(_onCameraMoved);
    on<MapSelectLocation>(_onSelectLocation);
    on<MapAddStopViewToggled>(_onAddStopViewToggled);
    on<MapToggleStopSelectionMode>(_onToggleStopSelectionMode);
    on<MapAddStopRequested>(_onAddStopRequested);
    on<MapStopsReordered>(_onStopsReordered);
    on<MapAutoFillStartFromGps>(_onAutoFillStartFromGps);
    on<MapUseCurrentLocationAsStart>(_onUseCurrentLocationAsStart);
    on<MapStartNavigationPressed>(_onStartNavigation);
    on<MapNavigationDecisionAcknowledged>(
      (_, emit) => emit(state.copyWith(clearNavigationDecision: true)),
    );
    on<MapNavigationPositionUpdated>(_onNavigationPositionUpdated);
    on<MapStopNavigationPressed>(_onStopNavigation);
    on<MapRideSaveAcknowledged>(
      (_, emit) => emit(state.copyWith(clearRideSaved: true)),
    );
    on<MapStartFreeRide>(_onStartFreeRide);
    on<MapStopFreeRide>(_onStopFreeRide);
  }

  @override
  Future<void> close() async {
    await _gpsSub?.cancel();
    await super.close();
  }

  Future<void> _onRouteRequested(
    MapRouteRequested event,
    Emitter<MapState> emit,
  ) async {
    final start = state.startPoint;
    final end = state.endPoint;
    if (start == null || end == null) {
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _errorSelectStartEndKey,
          isRouting: false,
        ),
      );
      return;
    }

    if (state.selectedLocation != null) {
      emit(state.copyWith(selectedLocation: null));
    }

    await _maybeRequestRoutes(emit);
  }

  void _onSharedRouteLoaded(
    MapSharedRouteLoaded event,
    Emitter<MapState> emit,
  ) {
    if (state.isNavigating) return;

    emit(
      state.copyWith(
        startPoint: event.start,
        endPoint: event.end,
        stops: event.stops,
        routeCorridor: event.corridor,
        isRouteActive: false,
        routeOptions: const [],
        selectedRouteIndex: 0,
        clearSelectedStepIndex: true,
        routePois: const [],
        clearSelectedPoiIndex: true,
        isAddStopVisible: false,
        isSelectingStopFromMap: false,
        selectedLocation: null,
      ),
    );

    add(MapRouteRequested());
  }

  void _onRouteSelectionChanged(
    MapRouteSelectionChanged event,
    Emitter<MapState> emit,
  ) {
    emit(
      state.copyWith(
        selectedRouteIndex: event.index,
        clearSelectedStepIndex: true,
        routePois: const [],
        clearSelectedPoiIndex: true,
      ),
    );
  }

  void _onRouteStepSelected(
    MapRouteStepSelected event,
    Emitter<MapState> emit,
  ) {
    emit(
      state.copyWith(
        selectedStepIndex: event.index,
        clearSelectedStepIndex: event.index == null,
      ),
    );
  }

  void _onRoutePoisUpdated(MapRoutePoisUpdated event, Emitter<MapState> emit) {
    emit(state.copyWith(routePois: event.pois, clearSelectedPoiIndex: true));
  }

  void _onRoutePoiSelected(MapRoutePoiSelected event, Emitter<MapState> emit) {
    emit(
      state.copyWith(
        selectedPoiIndex: event.index,
        clearSelectedPoiIndex: event.index == null,
      ),
    );
  }

  void _onClearRoutingRequested(
    MapClearRoutingRequested event,
    Emitter<MapState> emit,
  ) {
    emit(MapState(mapCenter: state.mapCenter, startPoint: state.startPoint));
  }

  void _onToggleStopSelectionMode(
    MapToggleStopSelectionMode event,
    Emitter<MapState> emit,
  ) {
    emit(
      state.copyWith(
        isSelectingStopFromMap: event.isSelecting,
        isAddStopVisible: !event.isSelecting && state.isAddStopVisible,
        selectedLocation: event.isSelecting ? null : state.selectedLocation,
      ),
    );
  }

  void _onCameraMoved(MapCameraMoved event, Emitter<MapState> emit) {
    emit(
      state.copyWith(
        mapCenter: event.center,
        mapBounds: event.bounds ?? state.mapBounds,
      ),
    );
  }

  void _onAddStopViewToggled(
    MapAddStopViewToggled event,
    Emitter<MapState> emit,
  ) {
    emit(state.copyWith(isAddStopVisible: event.visible));
  }

  void _onAddStopRequested(MapAddStopRequested event, Emitter<MapState> emit) {
    if (state.stops.contains(event.location)) return;

    final updatedStops = List<LocationEntity>.from(state.stops)
      ..add(event.location);
    emit(
      state.copyWith(
        stops: updatedStops,
        isAddStopVisible: false,
        isSelectingStopFromMap: false,
        selectedLocation: null,
        clearRouteCorridor: true,
      ),
    );
    add(MapRouteRequested());
  }

  Future<void> _onStopsReordered(
    MapStopsReordered event,
    Emitter<MapState> emit,
  ) async {
    final allPoints = <LocationEntity>[
      if (state.startPoint != null) state.startPoint!,
      ...state.stops,
      if (state.endPoint != null) state.endPoint!,
    ];
    if (allPoints.isEmpty) return;

    final item = allPoints.removeAt(event.oldIndex);
    allPoints.insert(event.newIndex, item);

    emit(
      state.copyWith(
        startPoint: allPoints.first,
        endPoint: allPoints.length > 1 ? allPoints.last : null,
        stops: allPoints.length > 2
            ? allPoints.sublist(1, allPoints.length - 1)
            : const [],
        routeNeedsUpdate: true,
        clearRouteCorridor: true,
      ),
    );
  }

  Future<void> _onAutoFillStartFromGps(
    MapAutoFillStartFromGps event,
    Emitter<MapState> emit,
  ) async {
    if (state.startPoint != null) return;

    final location = await fetchCurrentGpsLocation(_reverseGeocode);
    if (!isClosed && location != null && state.startPoint == null) {
      emit(state.copyWith(startPoint: location, status: MapStatus.success));
      if (state.endPoint != null && !state.isRouteActive && !state.isRouting) {
        add(MapRouteRequested());
      }
    }
  }

  Future<void> _onUseCurrentLocationAsStart(
    MapUseCurrentLocationAsStart event,
    Emitter<MapState> emit,
  ) async {
    final location = await fetchCurrentGpsLocation(_reverseGeocode);
    if (!isClosed && location != null) {
      emit(
        state.copyWith(
          startPoint: location,
          status: MapStatus.success,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          clearRouteCorridor: true,
        ),
      );
      if (state.endPoint != null) {
        add(MapRouteRequested());
      }
    }
  }

  List<RouteEntity> _buildRouteOptions(
    List<RouteEntity> fastestList,
    List<RouteEntity> freeList,
  ) {
    final fastest = fastestList.isNotEmpty ? fastestList.first : null;
    final free = freeList.isNotEmpty ? freeList.first : null;

    if (fastest == null) {
      return free == null
          ? const []
          : [free.copyWith(category: RouteCategory.free, hasToll: false)];
    }

    final sameAsFree = free != null && _routesEquivalent(fastest, free);
    if (free == null || sameAsFree) {
      return [
        fastest.copyWith(category: RouteCategory.fastest, hasToll: false),
      ];
    }

    return [
      fastest.copyWith(category: RouteCategory.fastest, hasToll: true),
      free.copyWith(category: RouteCategory.free, hasToll: false),
    ];
  }

  bool _routesEquivalent(RouteEntity a, RouteEntity b) {
    final distClose = (a.distanceMeters - b.distanceMeters).abs() < 50;
    final durClose = (a.durationSeconds - b.durationSeconds).abs() < 10;
    return distClose && durClose;
  }

  List<Point> _buildWaypoints() {
    final mid = state.routeCorridor.isNotEmpty
        ? List<Point>.from(state.routeCorridor)
        : state.stops.map((s) => s.point).toList();

    const maxCoordinates = 25;
    if (mid.length > maxCoordinates - 2) {
      final allowed = maxCoordinates - 2;
      final step = mid.length / allowed;
      mid
        ..setRange(
          0,
          allowed,
          List<Point>.generate(allowed, (i) => mid[(i * step).floor()]),
        )
        ..removeRange(allowed, mid.length);
    }

    return [state.startPoint!.point, ...mid, state.endPoint!.point];
  }

  Future<void> _maybeRequestRoutes(Emitter<MapState> emit) async {
    final start = state.startPoint;
    final end = state.endPoint;
    if (start == null || end == null) return;

    emit(state.copyWith(isRouting: true, routeNeedsUpdate: false, error: null));
    late final List<RouteEntity> routes;
    try {
      final waypoints = _buildWaypoints();
      final results = await Future.wait([
        _getRoute(waypoints),
        _getRoute(waypoints, excludeToll: true),
      ]);
      routes = _buildRouteOptions(results[0], results[1]);
    } on MapboxException catch (e, st) {
      _logMapboxError(e, st);
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _mapboxErrorMessage(e),
          isRouting: false,
          isRouteActive: false,
          routePois: const [],
          clearSelectedPoiIndex: true,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
        ),
      );
      return;
    } catch (e, st) {
      _logUnexpectedError('getRoute', e, st);
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _errorRouteFetchFailedKey,
          isRouting: false,
          isRouteActive: false,
          routePois: const [],
          clearSelectedPoiIndex: true,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
        ),
      );
      return;
    }

    if (routes.isEmpty) {
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _errorRouteNotFoundKey,
          isRouting: false,
          isRouteActive: false,
          clearSelectedStepIndex: true,
          routeOptions: const [],
          selectedRouteIndex: 0,
          routePois: const [],
          clearSelectedPoiIndex: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          routeOptions: routes,
          selectedRouteIndex: 0,
          status: MapStatus.success,
          isRouting: false,
          isRouteActive: true,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          selectedLocation: null,
        ),
      );
    }
  }

  void _logMapboxError(MapboxException exception, StackTrace stackTrace) {
    debugPrint('Mapbox error: $exception');
    debugPrint('$stackTrace');
  }

  void _logUnexpectedError(
    String operation,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint('MapBloc $operation error: $error');
    debugPrint('$stackTrace');
  }

  String _mapboxErrorMessage(MapboxException exception) {
    switch (exception.type) {
      case MapboxErrorType.configuration:
        return _errorConfigurationKey;
      case MapboxErrorType.unauthorized:
        return _errorUnauthorizedKey;
      case MapboxErrorType.rateLimited:
        return _errorRateLimitedKey;
      case MapboxErrorType.network:
        return _errorNetworkKey;
      case MapboxErrorType.invalidResponse:
        return _errorInvalidResponseKey;
      case MapboxErrorType.unknown:
        return _errorUnknownKey;
    }
  }
}
