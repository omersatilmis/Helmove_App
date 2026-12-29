part of 'map_bloc.dart';

extension _MapSearchHandlers on MapBloc {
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
          error: MapBloc._errorSearchFailedKey,
          isSearching: false,
        ),
      );
      return;
    }

    if (result == null) {
      emit(
        state.copyWith(
          status: MapStatus.error,
          error: MapBloc._errorLocationNotFoundKey,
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
          clearRouteCorridor: true,
        ),
      );
    }

    // Hedef seçildiyse ve başlangıç henüz yoksa GPS'ten otomatik doldur.
    if (!event.isStart && !event.isStop && state.startPoint == null) {
      final gps = await fetchCurrentGpsLocation(_reverseGeocode);
      if (!isClosed && gps != null && state.startPoint == null) {
        emit(state.copyWith(startPoint: gps, status: MapStatus.success));
      }
    }

    // Her iki uç hazırsa rotayı otomatik iste.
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
          error: MapBloc._errorSuggestionsFailedKey,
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
        label =
            geocoded?.label ??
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
          clearRouteCorridor: true,
        ),
      );
    }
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

    emit(
      state.copyWith(
        selectedLocation: event.location,
        isGeocoding: shouldReverseGeocode,
      ),
    );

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

  bool _isGenericLabel(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed == LocationEntity.selectedLocationLabel ||
        trimmed == 'Secili Konum') {
      return true;
    }
    final coordRegex = RegExp(r'^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$');
    return coordRegex.hasMatch(trimmed);
  }
}
