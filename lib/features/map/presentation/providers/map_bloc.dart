import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart' as geo;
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
import 'map_state.dart';
import '../../../../core/utils/navigation_mode_notifier.dart';
import '../../../../core/utils/route_geometry.dart';

export 'map_state.dart';

class MapBloc extends Bloc<MapEvent, MapState> {
  static const String _errorSearchFailedKey = 'map_error_search_failed';
  static const String _errorLocationNotFoundKey = 'map_error_location_not_found';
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
    on<MapRideSaveAcknowledged>((_, emit) => emit(state.copyWith(clearRideSaved: true)));
    on<MapStartFreeRide>(_onStartFreeRide);
    on<MapStopFreeRide>(_onStopFreeRide);
  }

  @override
  Future<void> close() async {
    await _gpsSub?.cancel();
    await super.close();
  }

  EventTransformer<MapSearchQueryChanged> _debounceSearch() {
    return (events, mapper) => events
        .debounceTime(const Duration(milliseconds: 350))
        .switchMap(mapper);
  }

  Future<void> _onSearchLocationRequested(
    MapSearchLocationRequested event,
    Emitter<MapState> emit,
  ) async {
    emit(
      state.copyWith(
        isSearching: true,
        isSuggesting: false,
        suggestions: const [],
        lastQuery: '',
        searchTargetIsStart: event.isStart,
        error: null,
      ),
    );
    LocationEntity? result;
    try {
      result = await _searchLocation(event.query, proximity: state.mapCenter);
    } on MapboxException catch (e, st) {
      _logMapboxError(e, st);
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _mapboxErrorMessage(e),
          isSearching: false,
        ),
      );
      return;
    } catch (e, st) {
      _logUnexpectedError('searchLocation', e, st);
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _errorSearchFailedKey,
          isSearching: false,
        ),
      );
      return;
    }

    if (result == null) {
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: _errorLocationNotFoundKey,
          isSearching: false,
        ),
      );
      return;
    }

    if (event.isStart) {
      emit(
        state.copyWith(
          startPoint: result,
          status: MapStatus.success,
          isSearching: false,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          // Kullanıcı start/end'i elle değiştirdi → önceden yüklenmiş
          // güzergâh koridoru artık geçersiz (bkz. MapState.routeCorridor).
          clearRouteCorridor: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          endPoint: result,
          status: MapStatus.success,
          isSearching: false,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          // Kullanıcı start/end'i elle değiştirdi → önceden yüklenmiş
          // güzergâh koridoru artık geçersiz (bkz. MapState.routeCorridor).
          clearRouteCorridor: true,
        ),
      );
    }
  }

  Future<void> _onSearchQueryChanged(
    MapSearchQueryChanged event,
    Emitter<MapState> emit,
  ) async {
    await _fetchSuggestions(
      query: event.query,
      isStart: event.isStart,
      isStop: event.isStop,
      emit: emit,
      force: false,
    );
  }

  Future<void> _onSearchSuggestionsRequested(
    MapSearchSuggestionsRequested event,
    Emitter<MapState> emit,
  ) async {
    await _fetchSuggestions(
      query: event.query,
      isStart: event.isStart,
      isStop: event.isStop,
      emit: emit,
      force: true,
    );
  }

  Future<void> _onSearchSuggestionSelected(
    MapSearchSuggestionSelected event,
    Emitter<MapState> emit,
  ) async {
    emit(
      state.copyWith(
        suggestions: const [],
        isSuggesting: false,
        lastQuery: '',
        searchTargetIsStart: event.isStart,
        searchTargetIsStop: event.isStop,
        isSearching: false,
      ),
    );

    if (event.isStart) {
      emit(
        state.copyWith(
          startPoint: event.location,
          status: MapStatus.success,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          // Kullanıcı start/end'i elle değiştirdi → önceden yüklenmiş
          // güzergâh koridoru artık geçersiz (bkz. MapState.routeCorridor).
          clearRouteCorridor: true,
        ),
      );
    } else if (event.isStop) {
      add(MapAddStopRequested(event.location));
    } else {
      emit(
        state.copyWith(
          endPoint: event.location,
          status: MapStatus.success,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          // Kullanıcı start/end'i elle değiştirdi → önceden yüklenmiş
          // güzergâh koridoru artık geçersiz (bkz. MapState.routeCorridor).
          clearRouteCorridor: true,
        ),
      );
    }

    // If we now have both endpoints, auto-fetch the route
    if (!event.isStop && state.startPoint != null && state.endPoint != null) {
      add(MapRouteRequested());
    }
  }

  void _onSearchFiltersUpdated(
    MapSearchFiltersUpdated event,
    Emitter<MapState> emit,
  ) {
    emit(state.copyWith(searchFilters: event.filters));

    final query = state.lastQuery.trim();
    if (query.length < 2) return;
    add(
      MapSearchSuggestionsRequested(
        query: query,
        isStart: state.searchTargetIsStart,
        isStop: state.searchTargetIsStop,
      ),
    );
  }

  void _onSearchFieldCleared(
    MapSearchFieldCleared event,
    Emitter<MapState> emit,
  ) {
    emit(
      state.copyWith(
        clearStartPoint: event.isStart,
        clearEndPoint: !event.isStart,
        isSearching: false,
        isSuggesting: false,
        suggestions: const [],
        lastQuery: '',
        isRouting: false,
        isRouteActive: false,
        routeOptions: const [],
        selectedRouteIndex: 0,
        clearSelectedStepIndex: true,
        routePois: const [],
        clearSelectedPoiIndex: true,
        error: null,
      ),
    );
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

    // Destination card'ı hemen kapat — rota yüklenirken eski menü görünmesin.
    if (state.selectedLocation != null) {
      emit(state.copyWith(selectedLocation: null));
    }

    await _maybeRequestRoutes(emit);
  }

  void _onSharedRouteLoaded(
    MapSharedRouteLoaded event,
    Emitter<MapState> emit,
  ) {
    // Navigasyon sürerken rotayı altından çekmek tehlikeli — organizatör
    // grup rotasını güncellese bile aktif sürüş bozulmaz.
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

  Future<void> _fetchSuggestions({
    required String query,
    required bool isStart,
    bool isStop = false,
    required Emitter<MapState> emit,
    required bool force,
  }) async {
    final trimmed = query.trim();
    final isTargetChanged =
        state.searchTargetIsStart != isStart ||
        state.searchTargetIsStop != isStop;
    final isDuplicateQuery =
        !force && trimmed == state.lastQuery && !isTargetChanged;

    emit(
      state.copyWith(
        lastQuery: trimmed,
        searchTargetIsStart: isStart,
        searchTargetIsStop: isStop,
      ),
    );

    if (trimmed.length < 2) {
      emit(state.copyWith(isSuggesting: false, suggestions: const []));
      return;
    }

    if (isDuplicateQuery &&
        (state.isSuggesting || state.suggestions.isNotEmpty)) {
      return;
    }

    emit(state.copyWith(isSuggesting: true, error: null));

    try {
      final filters = state.searchFilters;
      final proximity = filters.useProximity ? state.mapCenter : null;
      final bbox = filters.useMapBounds ? state.mapBounds : null;
      final types = filters.types.isEmpty ? null : filters.types.toList();

      final results = await _searchSuggestions(
        trimmed,
        proximity: proximity,
        bbox: bbox,
        types: types,
        limit: filters.limit,
      );

      emit(state.copyWith(suggestions: results, isSuggesting: false));
    } on MapboxException catch (e, st) {
      _logMapboxError(e, st);
      emit(
        state.copyWith(
          suggestions: const [],
          isSuggesting: false,
          error: _mapboxErrorMessage(e),
        ),
      );
    } catch (e, st) {
      _logUnexpectedError('searchSuggestions', e, st);
      emit(
        state.copyWith(
          suggestions: const [],
          isSuggesting: false,
          error: _errorSuggestionsFailedKey,
        ),
      );
    }
  }

  Future<void> _onPointSelectedFromMap(
    MapPointSelectedFromMap event,
    Emitter<MapState> emit,
  ) async {
    emit(
      state.copyWith(
        isSearching: true,
        isSuggesting: false,
        suggestions: const [],
        error: null,
      ),
    );

    String label;
    if (event.label != null && event.label!.isNotEmpty) {
      label = event.label!;
    } else {
      try {
        final geocoded = await _reverseGeocode(event.point);
        label = geocoded?.label ??
            '${event.point.coordinates.lat.toStringAsFixed(5)}, ${event.point.coordinates.lng.toStringAsFixed(5)}';
      } on MapboxException catch (e, st) {
        _logMapboxError(e, st);
        label =
            '${event.point.coordinates.lat.toStringAsFixed(5)}, ${event.point.coordinates.lng.toStringAsFixed(5)}';
      } catch (e, st) {
        _logUnexpectedError('reverseGeocode', e, st);
        label =
            '${event.point.coordinates.lat.toStringAsFixed(5)}, ${event.point.coordinates.lng.toStringAsFixed(5)}';
      }
    }

    final result = LocationEntity(point: event.point, label: label);

    if (event.isStart) {
      emit(
        state.copyWith(
          startPoint: result,
          status: MapStatus.success,
          isSearching: false,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          // Kullanıcı start/end'i elle değiştirdi → önceden yüklenmiş
          // güzergâh koridoru artık geçersiz (bkz. MapState.routeCorridor).
          clearRouteCorridor: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          endPoint: result,
          status: MapStatus.success,
          isSearching: false,
          isRouteActive: false,
          routeOptions: const [],
          selectedRouteIndex: 0,
          clearSelectedStepIndex: true,
          routePois: const [],
          clearSelectedPoiIndex: true,
          // Kullanıcı start/end'i elle değiştirdi → önceden yüklenmiş
          // güzergâh koridoru artık geçersiz (bkz. MapState.routeCorridor).
          clearRouteCorridor: true,
        ),
      );
    }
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
    // startPoint (GPS başlangıcı) korunur — sadece hedef + rota temizlenir.
    // Aksi halde yeni hedef seçilince rota için iki nokta olmaz ve yol çizilmez.
    emit(MapState(
      mapCenter: state.mapCenter,
      startPoint: state.startPoint,
    ));
  }

  void _onToggleStopSelectionMode(
    MapToggleStopSelectionMode event,
    Emitter<MapState> emit,
  ) {
    emit(state.copyWith(
      isSelectingStopFromMap: event.isSelecting,
      isAddStopVisible: !event.isSelecting && state.isAddStopVisible,
      selectedLocation: event.isSelecting ? null : state.selectedLocation,
    ));
  }

  void _onCameraMoved(MapCameraMoved event, Emitter<MapState> emit) {
    emit(
      state.copyWith(
        mapCenter: event.center,
        mapBounds: event.bounds ?? state.mapBounds,
      ),
    );
  }

  Future<void> _onSelectLocation(
    MapSelectLocation event,
    Emitter<MapState> emit,
  ) async {
    if (event.location == null) {
      emit(state.copyWith(selectedLocation: null));
      return;
    }

    final label = event.location!.label.trim();
    final shouldReverseGeocode =
        event.preferReverseGeocode || _isGenericLabel(label);

    // Emit initial selection
    emit(
      state.copyWith(
        selectedLocation: event.location,
        isGeocoding: shouldReverseGeocode,
      ),
    );

    // If it's a raw coordinate (generic label), try to get the real address
    if (shouldReverseGeocode) {
      try {
        final geocodedLocation = await _reverseGeocode(
          event.location!.point,
          types: event.reverseGeocodeTypes,
        );
        if (geocodedLocation != null && !isClosed) {
          if (_isGenericLabel(label)) {
            emit(
              state.copyWith(
                selectedLocation: geocodedLocation,
                isGeocoding: false,
              ),
            );
          } else {
            final current = event.location!;
            emit(
              state.copyWith(
                selectedLocation: current.copyWith(
                  subtitle: geocodedLocation.subtitle,
                  placeName: current.placeName ?? geocodedLocation.placeName,
                  context: current.context ?? geocodedLocation.context,
                ),
                isGeocoding: false,
              ),
            );
          }
        } else if (!isClosed) {
          emit(state.copyWith(isGeocoding: false));
        }
      } on MapboxException catch (e, st) {
        _logMapboxError(e, st);
        if (!isClosed) emit(state.copyWith(isGeocoding: false));
      } catch (e, st) {
        _logUnexpectedError('reverseGeocode', e, st);
        if (!isClosed) emit(state.copyWith(isGeocoding: false));
      }
    }
  }

  void _onAddStopViewToggled(
    MapAddStopViewToggled event,
    Emitter<MapState> emit,
  ) {
    emit(state.copyWith(isAddStopVisible: event.visible));
  }

  bool _isGenericLabel(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed == LocationEntity.selectedLocationLabel ||
        trimmed == 'Secili Konum') {
      return true;
    }
    final coordRegex = RegExp(r'^-?\d+(\.\d+)?\\s*,\\s*-?\d+(\\.\\d+)?$');
    return coordRegex.hasMatch(trimmed);
  }

  /// En hızlı ve ücretsiz rotaları karşılaştırıp iki seçenek üretir.
  /// - En hızlı ile ücretsiz aynıysa → tek seçenek (paralı yol yok).
  /// - Farklıysa → [En Hızlı (paralı), Ücretsiz] iki seçenek.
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

    // Ücretsiz rota yoksa ya da en hızlıyla aynıysa → en hızlı paralı yol içermiyor.
    final sameAsFree = free != null && _routesEquivalent(fastest, free);
    if (free == null || sameAsFree) {
      return [fastest.copyWith(category: RouteCategory.fastest, hasToll: false)];
    }

    // Farklılar → en hızlı paralı yol kullanıyor demektir.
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

  /// Directions isteğinin waypoint dizisi.
  ///
  /// Ara noktalar ya kullanıcının durakları ya da güzergâh koridorudur —
  /// ikisi aynı anda dolu olamaz (koridor yüklenince durak eklemek koridoru
  /// temizler, bkz. `_onAddStopRequested`). Yine de savunmacı davranıp
  /// koridora öncelik veriyoruz ve Mapbox'ın 25 koordinat sınırını aşmıyoruz.
  List<Point> _buildWaypoints() {
    final mid = state.routeCorridor.isNotEmpty
        ? List<Point>.from(state.routeCorridor)
        : state.stops.map((s) => s.point).toList();

    const maxCoordinates = 25;
    if (mid.length > maxCoordinates - 2) {
      // Baş/son korunur, ortadan eşit aralıklarla seyreltilir.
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
      // İki seçenek: en hızlı (paralı yol olabilir) + tamamen ücretsiz (toll hariç).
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

  void _onAddStopRequested(
    MapAddStopRequested event,
    Emitter<MapState> emit,
  ) {
    if (state.stops.contains(event.location)) return;

    final updatedStops = List<LocationEntity>.from(state.stops)
      ..add(event.location);
    emit(state.copyWith(
      stops: updatedStops,
      isAddStopVisible: false,
      isSelectingStopFromMap: false,
      selectedLocation: null,
      // Kullanıcı durak ekledi — niyeti güzergâh koridorunu ezer.
      clearRouteCorridor: true,
    ));
    add(MapRouteRequested());
  }

  Future<void> _onStopsReordered(
    MapStopsReordered event,
    Emitter<MapState> emit,
  ) async {
    // Tüm noktaları tek bir listede topla
    final List<LocationEntity> allPoints = [];
    if (state.startPoint != null) allPoints.add(state.startPoint!);
    allPoints.addAll(state.stops);
    if (state.endPoint != null) allPoints.add(state.endPoint!);

    if (allPoints.isEmpty) return;

    int newIndex = event.newIndex;
    if (event.oldIndex < newIndex) {
      newIndex -= 1;
    }

    final item = allPoints.removeAt(event.oldIndex);
    allPoints.insert(newIndex, item);

    // Listeyi geri parçala
    final LocationEntity? newStart = allPoints.isNotEmpty ? allPoints.first : null;
    final LocationEntity? newEnd = allPoints.length > 1 ? allPoints.last : null;
    final List<LocationEntity> newStops = allPoints.length > 2 
        ? allPoints.sublist(1, allPoints.length - 1) 
        : [];

    emit(state.copyWith(
      startPoint: newStart,
      endPoint: newEnd,
      stops: newStops,
      routeNeedsUpdate: true,
      // Sıralama değişti — koridor artık bu diziyle uyumsuz.
      clearRouteCorridor: true,
    ));

    // Rota artık otomatik güncellenmiyor (Kullanıcı "Rota Yenile" basacak)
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

  /// GPS konumunu alır, reverse geocode dener; başarısız olursa koordinat label ile döner.
  /// Servis/izin yoksa null döner.
  Future<LocationEntity?> _fetchCurrentGpsLocation() async {
    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      final permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) return null;

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final point = Point(
        coordinates: Position(position.longitude, position.latitude),
      );

      LocationEntity? location;
      try {
        location = await _reverseGeocode(point);
      } catch (_) {}

      return location ??
          LocationEntity(
            point: point,
            label:
                '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}',
          );
    } catch (_) {
      return null;
    }
  }

  Future<void> _onAutoFillStartFromGps(
    MapAutoFillStartFromGps event,
    Emitter<MapState> emit,
  ) async {
    // Sayfa ilk açılışında: startPoint henüz seçilmemişse GPS'ten doldur.
    if (state.startPoint != null) return;

    final location = await _fetchCurrentGpsLocation();
    if (!isClosed && location != null && state.startPoint == null) {
      emit(state.copyWith(startPoint: location, status: MapStatus.success));
    }
  }

  Future<void> _onUseCurrentLocationAsStart(
    MapUseCurrentLocationAsStart event,
    Emitter<MapState> emit,
  ) async {
    // Kullanıcı "Konumunuz" butonuna bastı — mevcut GPS'i başlangıç yap.
    final location = await _fetchCurrentGpsLocation();
    if (!isClosed && location != null) {
      emit(state.copyWith(
        startPoint: location,
        status: MapStatus.success,
        isRouteActive: false,
        routeOptions: const [],
        selectedRouteIndex: 0,
        clearSelectedStepIndex: true,
        routePois: const [],
        clearSelectedPoiIndex: true,
        // Kullanıcı başlangıcı GPS'e çekti → koridor geçersiz.
        clearRouteCorridor: true,
      ));
    }
  }

  /// GPS ile rota başlangıcı arasındaki bu mesafeyi aşan farkta kullanıcıya
  /// "başlangıca mı gidelim, bitişe mi?" sorulur.
  static const double _kNavigationStartThresholdMeters = 300.0;

  Future<void> _onStartNavigation(
    MapStartNavigationPressed event,
    Emitter<MapState> emit,
  ) async {
    if (state.isNavigating) return;

    final routeStart = state.startPoint;
    final routeEnd = state.endPoint;
    if (routeStart == null || routeEnd == null) {
      emit(state.copyWith(
        status: MapStatus.error,
        error: _errorCreateRouteFirstKey,
      ));
      return;
    }

    final gpsLocation = await _fetchCurrentGpsLocation();
    if (isClosed) return;

    // GPS yoksa navigasyona GİRME. Aksi halde kullanıcı, ekranda başka bir
    // rota çiziliyken kendi konumundan bağımsız bir navigasyona düşer.
    if (gpsLocation == null) {
      emit(state.copyWith(
        status: MapStatus.error,
        error: _errorLocationUnavailableKey,
      ));
      return;
    }

    var target = event.target;
    if (target == null) {
      final distance = RouteGeometry.distanceMeters(
        gpsLocation.point,
        routeStart.point,
      );
      if (distance > _kNavigationStartThresholdMeters) {
        // Karar UI'a bırakılır; seçim gelince bu handler tekrar çalışır.
        emit(state.copyWith(
          navigationDecision: NavigationDecisionRequest(
            gpsLocation: gpsLocation,
            routeStart: routeStart,
            routeEnd: routeEnd,
            distanceToStartMeters: distance,
          ),
        ));
        return;
      }
      // Zaten başlangıçtayız — soru sormadan rotayı başlat.
      target = NavigationTarget.routeEnd;
    }

    switch (target) {
      case NavigationTarget.routeEnd:
        emit(state.copyWith(
          startPoint: gpsLocation,
          clearNavigationDecision: true,
          // Arkada kalan koridor noktaları waypoint olarak kalırsa Directions
          // geri dönüş üretir — yalnızca ilerideki koridoru tut.
          routeCorridor: _corridorAhead(gpsLocation.point),
        ));
      case NavigationTarget.routeStart:
        emit(state.copyWith(
          suspendedRoute: SuspendedRoute(
            startPoint: routeStart,
            endPoint: routeEnd,
            stops: state.stops,
            routeCorridor: state.routeCorridor,
          ),
          startPoint: gpsLocation,
          endPoint: routeStart, // hedef = buluşma noktası
          stops: const [],
          clearRouteCorridor: true, // koridor A→B'ye ait, C→A için geçersiz
          clearNavigationDecision: true,
        ));
    }

    await _maybeRequestRoutes(emit);
    if (isClosed) return;

    if (state.routeOptions.isEmpty) {
      // Rota alınamadı — askıya alınan asıl rotayı geri ver, navigasyona girme.
      _restoreSuspendedRoute(emit);
      return;
    }

    navigationModeNotifier.value = true;
    emit(state.copyWith(
      isNavigating: true,
      activeNavigationTarget: target,
      selectedStepIndex: 0,
    ));

    _beginOffRouteWatch();

    try {
      await _recordingService.start();
    } catch (e) {
      debugPrint('RideRecordingService.start error: $e');
    }
  }

  Future<void> _onStopNavigation(
    MapStopNavigationPressed event,
    Emitter<MapState> emit,
  ) async {
    if (!state.isNavigating) return;
    navigationModeNotifier.value = false;
    _endOffRouteWatch();

    emit(state.copyWith(
      isNavigating: false,
      clearCurrentSpeedKmh: true,
      clearActiveNavigationTarget: true,
      isRerouting: false,
    ));

    // Kayıt, hedef hâlâ buluşma noktasıyken persist edilir ki kaydedilen
    // sürüş doğru etiketlensin; asıl rota ondan SONRA geri yüklenir.
    await _stopAndPersistRecording(emit);
    if (isClosed) return;
    _restoreSuspendedRoute(emit);
  }

  // ── Rotadan sapma tespiti ve güvenli yeniden rotalama ─────────────────────

  /// Rotaya dik mesafe bu değeri aşarsa sapma sayılmaya başlanır. 70 m,
  /// paralel servis yolu/köprü ayrımı için yeterli; daha düşük eşikler şehir
  /// içi GPS multipath'inde (30-40 m sapma) yanlış tetiklenir.
  static const double _kOffRouteThresholdMeters = 70.0;

  /// Yeniden rotalamadan önce gereken ardışık sapma tick'i (~4 sn).
  static const int _kOffRouteConsecutiveTicks = 4;

  /// İki yeniden rotalama arasındaki en kısa süre.
  static const Duration _kRerouteCooldown = Duration(seconds: 20);

  int _offRouteTicks = 0;
  double? _lastOffRouteDistance;
  DateTime? _lastRerouteAt;
  bool _rerouteInFlight = false;

  void _beginOffRouteWatch() {
    _offRouteTicks = 0;
    _lastOffRouteDistance = null;
    _lastRerouteAt = null;
    _rerouteInFlight = false;
    _gpsSub?.cancel();
    _gpsSub = _recordingService.pointStream.listen((point) {
      if (isClosed) return;
      add(
        MapNavigationPositionUpdated(
          Point(coordinates: Position(point.longitude, point.latitude)),
        ),
      );
    });
  }

  void _endOffRouteWatch() {
    _gpsSub?.cancel();
    _gpsSub = null;
    _offRouteTicks = 0;
    _lastOffRouteDistance = null;
    _rerouteInFlight = false;
  }

  Future<void> _onNavigationPositionUpdated(
    MapNavigationPositionUpdated event,
    Emitter<MapState> emit,
  ) async {
    if (!state.isNavigating || state.routeOptions.isEmpty) return;
    if (state.isRouting || _rerouteInFlight) return;

    final line = _activeRouteLine();
    final projection = RouteGeometry.project(event.position, line);
    if (projection == null) return;

    if (projection.distanceMeters <= _kOffRouteThresholdMeters) {
      _offRouteTicks = 0;
      _lastOffRouteDistance = null;
      return;
    }

    // Mesafe azalıyorsa kullanıcı rotaya geri dönüyor demektir — tetikleme.
    final previous = _lastOffRouteDistance;
    if (previous != null && projection.distanceMeters < previous) {
      _offRouteTicks = 0;
      _lastOffRouteDistance = projection.distanceMeters;
      return;
    }
    _lastOffRouteDistance = projection.distanceMeters;

    if (++_offRouteTicks < _kOffRouteConsecutiveTicks) return;

    final lastReroute = _lastRerouteAt;
    if (lastReroute != null &&
        DateTime.now().difference(lastReroute) < _kRerouteCooldown) {
      return;
    }

    await _rerouteFrom(event.position, projection, line, emit);
  }

  /// Sapma sonrası rotayı yeniden kurar.
  ///
  /// Kaçırılan waypoint'e GERİ DÖNDÜRMEZ (tehlikeli U dönüşü riski). Bunun
  /// yerine güzergâh üzerinde yeterince ileride bir "rejoin" noktası seçer ve
  /// rotayı `konum → rejoin → kalan koridor → hedef` olarak ister; dönüşün
  /// nerede yapılacağı kararı Mapbox'ın rota motoruna bırakılır.
  Future<void> _rerouteFrom(
    Point position,
    PolylineProjection projection,
    List<Point> line,
    Emitter<MapState> emit,
  ) async {
    _rerouteInFlight = true;
    _lastRerouteAt = DateTime.now();
    _offRouteTicks = 0;
    _lastOffRouteDistance = null;

    try {
      // Hıza uyarlanmış ileri mesafe: otoyolda sabit 400 m ~11 sn eder,
      // sürücü rejoin noktasını geçip anında ikinci sapmaya düşer.
      final speed = state.currentSpeedKmh ?? 50;
      final aheadMeters = (400 + speed * 8).clamp(400.0, 1500.0);

      final totalLength = RouteGeometry.totalLength(line);
      final remainingAfterRejoin =
          totalLength - (projection.traveledMeters + aheadMeters);
      final useRejoin = remainingAfterRejoin > 500;

      final aheadCorridor = _corridorAhead(
        position,
        extraAheadMeters: aheadMeters,
      );

      final corridor = <Point>[
        if (useRejoin)
          RouteGeometry.pointAhead(line, projection, aheadMeters).point,
        ...aheadCorridor,
      ];

      emit(state.copyWith(
        startPoint: LocationEntity(
          point: position,
          label: LocationEntity.currentLocationLabel,
        ),
        routeCorridor: corridor,
        isRerouting: true,
      ));

      await _maybeRequestRoutes(emit);
      if (isClosed) return;

      // Rota değişti — adım göstergesi baştan başlamalı.
      emit(state.copyWith(selectedStepIndex: 0, isRerouting: false));
    } finally {
      _rerouteInFlight = false;
    }
  }

  /// "Başlangıca git" modunda askıya alınan asıl rotayı geri yükler ve
  /// yeniden hesaplatır. Askıda rota yoksa hiçbir şey yapmaz.
  void _restoreSuspendedRoute(Emitter<MapState> emit) {
    final suspended = state.suspendedRoute;
    if (suspended == null) return;

    emit(state.copyWith(
      startPoint: suspended.startPoint,
      endPoint: suspended.endPoint,
      stops: suspended.stops,
      routeCorridor: suspended.routeCorridor,
      clearSuspendedRoute: true,
    ));
    add(MapRouteRequested());
  }

  /// Koridorun yalnızca [from] noktasının ilerisinde kalan kısmı.
  ///
  /// Aktif rota geometrisi üzerindeki ilerlemeye göre budar; rota yoksa
  /// koridoru olduğu gibi bırakır.
  List<Point> _corridorAhead(Point from, {double extraAheadMeters = 0}) {
    final corridor = state.routeCorridor;
    if (corridor.isEmpty || state.routeOptions.isEmpty) return corridor;

    final line = _activeRouteLine();
    if (line.length < 2) return corridor;

    final here = RouteGeometry.project(from, line);
    if (here == null) return corridor;
    final cutoff = here.traveledMeters + extraAheadMeters;

    return corridor.where((point) {
      final projection = RouteGeometry.project(point, line);
      return projection == null || projection.traveledMeters > cutoff;
    }).toList();
  }

  /// Seçili rotanın polyline noktaları.
  List<Point> _activeRouteLine() {
    if (state.routeOptions.isEmpty) return const [];
    final index = state.selectedRouteIndex.clamp(0, state.routeOptions.length - 1);
    return state.routeOptions[index].geometry.coordinates
        .map((position) => Point(coordinates: position))
        .toList();
  }

  // ── Serbest sürüş (navigasyonsuz tek tuşla rota kaydı) ─────────────────────

  Future<void> _onStartFreeRide(
    MapStartFreeRide event,
    Emitter<MapState> emit,
  ) async {
    if (state.isNavigating || state.isFreeRiding) return;
    emit(state.copyWith(isFreeRiding: true));
    try {
      await _recordingService.start();
    } catch (e) {
      debugPrint('RideRecordingService.start (free ride) error: $e');
      if (!isClosed) emit(state.copyWith(isFreeRiding: false));
    }
  }

  Future<void> _onStopFreeRide(
    MapStopFreeRide event,
    Emitter<MapState> emit,
  ) async {
    if (!state.isFreeRiding) return;
    emit(state.copyWith(isFreeRiding: false, clearCurrentSpeedKmh: true));
    await _stopAndPersistRecording(emit);
  }

  /// Kaydı durdurur, backend'e yazar; kaydedilen sürüşü (id'li) state'e koyar
  /// ki UI "rotayı paylaş" prompt'unu gösterebilsin.
  Future<void> _stopAndPersistRecording(Emitter<MapState> emit) async {
    try {
      final ride = await _recordingService.stop();
      if (ride != null && !isClosed) {
        try {
          final saved = await _rideRepository.createRide(ride);
          if (!isClosed) {
            emit(state.copyWith(rideSaved: true, lastSavedRide: saved));
          }
        } catch (e) {
          debugPrint('Failed to save ride: $e');
          if (!isClosed) emit(state.copyWith(rideSaved: false));
        }
      }
    } catch (e) {
      debugPrint('RideRecordingService.stop error: $e');
    }
  }
}
