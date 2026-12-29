part of 'map_bloc.dart';

/// GPS ile rota başlangıcı arasındaki bu mesafeyi aşan farkta kullanıcıya
/// "başlangıca mı gidelim, bitişe mi?" sorulur.
const double _kNavigationStartThresholdMeters = 300.0;

/// Rotaya dik mesafe bu değeri aşarsa sapma sayılmaya başlanır.
const double _kOffRouteThresholdMeters = 70.0;

/// Yeniden rotalamadan önce gereken ardışık sapma tick'i (~4 sn).
const int _kOffRouteConsecutiveTicks = 4;

/// İki yeniden rotalama arasındaki en kısa süre.
const Duration _kRerouteCooldown = Duration(seconds: 20);

extension _MapNavigationHandlers on MapBloc {
  Future<void> _onStartNavigation(
    MapStartNavigationPressed event,
    Emitter<MapState> emit,
  ) async {
    if (state.isNavigating) return;

    final routeStart = state.startPoint;
    final routeEnd = state.endPoint;
    if (routeStart == null || routeEnd == null) {
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: MapBloc._errorCreateRouteFirstKey,
        ),
      );
      return;
    }

    final gpsLocation = await fetchCurrentGpsLocation(_reverseGeocode);
    if (isClosed) return;

    if (gpsLocation == null) {
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: MapBloc._errorLocationUnavailableKey,
        ),
      );
      return;
    }

    var target = event.target;
    if (target == null) {
      final distance = RouteGeometry.distanceMeters(
        gpsLocation.point,
        routeStart.point,
      );
      if (distance > _kNavigationStartThresholdMeters) {
        emit(
          state.copyWith(
            navigationDecision: NavigationDecisionRequest(
              gpsLocation: gpsLocation,
              routeStart: routeStart,
              routeEnd: routeEnd,
              distanceToStartMeters: distance,
            ),
          ),
        );
        return;
      }
      target = NavigationTarget.routeEnd;
    }

    switch (target) {
      case NavigationTarget.routeEnd:
        emit(
          state.copyWith(
            startPoint: gpsLocation,
            clearNavigationDecision: true,
            routeCorridor: _corridorAhead(gpsLocation.point),
          ),
        );
      case NavigationTarget.routeStart:
        emit(
          state.copyWith(
            suspendedRoute: SuspendedRoute(
              startPoint: routeStart,
              endPoint: routeEnd,
              stops: state.stops,
              routeCorridor: state.routeCorridor,
            ),
            startPoint: gpsLocation,
            endPoint: routeStart,
            stops: const [],
            clearRouteCorridor: true,
            clearNavigationDecision: true,
          ),
        );
    }

    await _maybeRequestRoutes(emit);
    if (isClosed) return;

    if (state.routeOptions.isEmpty) {
      _restoreSuspendedRoute(emit);
      return;
    }

    navigationModeNotifier.value = true;
    emit(
      state.copyWith(
        isNavigating: true,
        activeNavigationTarget: target,
        selectedStepIndex: 0,
      ),
    );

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

    emit(
      state.copyWith(
        isNavigating: false,
        clearCurrentSpeedKmh: true,
        clearActiveNavigationTarget: true,
        isRerouting: false,
      ),
    );

    await _stopAndPersistRecording(emit);
    if (isClosed) return;
    _restoreSuspendedRoute(emit);
  }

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

      emit(
        state.copyWith(
          startPoint: LocationEntity(
            point: position,
            label: LocationEntity.currentLocationLabel,
          ),
          routeCorridor: corridor,
          isRerouting: true,
        ),
      );

      await _maybeRequestRoutes(emit);
      if (isClosed) return;

      emit(state.copyWith(selectedStepIndex: 0, isRerouting: false));
    } finally {
      _rerouteInFlight = false;
    }
  }

  void _restoreSuspendedRoute(Emitter<MapState> emit) {
    final suspended = state.suspendedRoute;
    if (suspended == null) return;

    emit(
      state.copyWith(
        startPoint: suspended.startPoint,
        endPoint: suspended.endPoint,
        stops: suspended.stops,
        routeCorridor: suspended.routeCorridor,
        clearSuspendedRoute: true,
      ),
    );
    add(MapRouteRequested());
  }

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

  List<Point> _activeRouteLine() {
    if (state.routeOptions.isEmpty) return const [];
    final index = state.selectedRouteIndex.clamp(
      0,
      state.routeOptions.length - 1,
    );
    return state.routeOptions[index].geometry.coordinates
        .map((position) => Point(coordinates: position))
        .toList();
  }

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
