import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../../ride_history/domain/entities/ride_entity.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/route_entity.dart';
import 'map_event.dart' show NavigationTarget;

enum MapStatus { initial, loading, success, error }

/// Bloc'un "navigasyon hedefi kararı gerekiyor" sinyali.
///
/// Kullanıcı "Başlat"a bastığında fiziksel konumu rotanın başlangıcından
/// uzaksa doldurulur ve navigasyona GİRİLMEZ. UI bunu görüp dialog gösterir,
/// seçimle `MapStartNavigationPressed(target: ...)` dispatch eder ve
/// `MapNavigationDecisionAcknowledged` ile sinyali temizler.
class NavigationDecisionRequest {
  /// Ölçümde kullanılan GPS konumu — UI tekrar GPS almasın diye taşınır.
  final LocationEntity gpsLocation;
  final LocationEntity routeStart;
  final LocationEntity routeEnd;
  final double distanceToStartMeters;

  const NavigationDecisionRequest({
    required this.gpsLocation,
    required this.routeStart,
    required this.routeEnd,
    required this.distanceToStartMeters,
  });
}

/// "Başlangıç noktasına git" modunda askıya alınan asıl rota.
///
/// Buluşma noktasına navigasyon biterken geri yüklenir; kullanıcı hazır
/// olunca aynı rotayı tekrar başlatabilir.
class SuspendedRoute {
  final LocationEntity startPoint;
  final LocationEntity endPoint;
  final List<LocationEntity> stops;
  final List<Point> routeCorridor;

  const SuspendedRoute({
    required this.startPoint,
    required this.endPoint,
    this.stops = const [],
    this.routeCorridor = const [],
  });
}

class MapSearchFilters {
  final bool useProximity;
  final bool useMapBounds;
  final Set<String> types;
  final int limit;

  const MapSearchFilters({
    this.useProximity = true,
    this.useMapBounds = false,
    this.types = const <String>{},
    this.limit = 6,
  });

  MapSearchFilters copyWith({
    bool? useProximity,
    bool? useMapBounds,
    Set<String>? types,
    int? limit,
  }) {
    return MapSearchFilters(
      useProximity: useProximity ?? this.useProximity,
      useMapBounds: useMapBounds ?? this.useMapBounds,
      types: types ?? this.types,
      limit: limit ?? this.limit,
    );
  }
}

class MapState {
  final MapStatus status;
  final LocationEntity? startPoint;
  final LocationEntity? endPoint;
  final List<RouteEntity> routeOptions;
  final int selectedRouteIndex;
  final int? selectedStepIndex;
  final bool isSearching;
  final bool isRouting;
  final bool isRouteActive;
  final bool isSuggesting;
  final List<LocationEntity> suggestions;
  final String lastQuery;
  final bool searchTargetIsStart;
  final MapSearchFilters searchFilters;
  final CoordinateBounds? mapBounds;
  final Point? mapCenter;
  final LocationEntity? selectedLocation;
  final List<LocationEntity> routePois;
  final int? selectedPoiIndex;
  final bool isAddStopVisible;
  final List<LocationEntity> stops;
  final bool searchTargetIsStop;
  final bool routeNeedsUpdate;
  final bool isGeocoding;
  final bool isSelectingStopFromMap;
  final String? error;
  final bool isNavigating;
  final double? currentSpeedKmh;
  final bool? rideSaved;

  /// Son kaydedilen sürüş (backend id'li) — kayıt sonrası "rotayı paylaş"
  /// prompt'u için. [MapRideSaveAcknowledged] ile temizlenir.
  final RideEntity? lastSavedRide;

  /// Serbest sürüş kaydı (navigasyonsuz, tek tuşla rota kaydetme) aktif mi.
  final bool isFreeRiding;

  /// Kullanıcıya görünmeyen güzergâh kısıtı. Grup sürüşü gibi önceden çizilmiş
  /// bir rota yüklendiğinde encoded geometry'den örneklenir ve Directions
  /// isteğinde start ile end arasına waypoint olarak enjekte edilir — böylece
  /// hesaplanan rota organizatörün planladığı yoldan sapmaz.
  ///
  /// [stops]'tan farklıdır: [stops] kullanıcının niyetidir (burada duracağım,
  /// UI'da listelenir/sıralanır/silinir), [routeCorridor] ise yalnızca
  /// güzergâh kısıtıdır ve UI'da hiç görünmez. Kullanıcı start/end'i elle
  /// değiştirdiğinde veya durak eklediğinde geçersizleşir, temizlenmelidir.
  final List<Point> routeCorridor;

  /// Doluysa UI "başlangıca mı, bitişe mi?" dialogunu gösterir. Tek seferlik
  /// sinyal — `MapNavigationDecisionAcknowledged` ile temizlenir.
  final NavigationDecisionRequest? navigationDecision;

  /// "Başlangıç noktasına git" modunda askıya alınan asıl rota.
  final SuspendedRoute? suspendedRoute;

  /// Aktif navigasyonun hedefi — buton metni ve varış davranışı için.
  final NavigationTarget? activeNavigationTarget;

  /// Rotadan sapma sonrası yeniden hesaplama sürüyor mu (UI banner'ı).
  final bool isRerouting;

  const MapState({
    this.status = MapStatus.initial,
    this.startPoint,
    this.endPoint,
    this.routeOptions = const [],
    this.selectedRouteIndex = 0,
    this.selectedStepIndex,
    this.isSearching = false,
    this.isRouting = false,
    this.isRouteActive = false,
    this.isSuggesting = false,
    this.suggestions = const [],
    this.lastQuery = '',
    this.searchTargetIsStart = true,
    this.searchFilters = const MapSearchFilters(),
    this.mapBounds,
    this.mapCenter,
    this.selectedLocation,
    this.routePois = const [],
    this.selectedPoiIndex,
    this.isAddStopVisible = false,
    this.stops = const [],
    this.searchTargetIsStop = false,
    this.routeNeedsUpdate = false,
    this.isGeocoding = false,
    this.isSelectingStopFromMap = false,
    this.error,
    this.isNavigating = false,
    this.currentSpeedKmh,
    this.rideSaved,
    this.lastSavedRide,
    this.isFreeRiding = false,
    this.routeCorridor = const [],
    this.navigationDecision,
    this.suspendedRoute,
    this.activeNavigationTarget,
    this.isRerouting = false,
  });

  MapState copyWith({
    MapStatus? status,
    LocationEntity? startPoint,
    LocationEntity? endPoint,
    bool clearStartPoint = false,
    bool clearEndPoint = false,
    List<RouteEntity>? routeOptions,
    int? selectedRouteIndex,
    int? selectedStepIndex,
    bool clearSelectedStepIndex = false,
    bool? isSearching,
    bool? isRouting,
    bool? isRouteActive,
    bool? isSuggesting,
    List<LocationEntity>? suggestions,
    String? lastQuery,
    bool? searchTargetIsStart,
    MapSearchFilters? searchFilters,
    CoordinateBounds? mapBounds,
    Point? mapCenter,
    LocationEntity? selectedLocation,
    List<LocationEntity>? routePois,
    int? selectedPoiIndex,
    bool clearSelectedPoiIndex = false,
    bool? isAddStopVisible,
    List<LocationEntity>? stops,
    bool? searchTargetIsStop,
    bool? routeNeedsUpdate,
    bool? isGeocoding,
    bool? isSelectingStopFromMap,
    String? error,
    bool? isNavigating,
    double? currentSpeedKmh,
    bool clearCurrentSpeedKmh = false,
    bool? rideSaved,
    bool clearRideSaved = false,
    RideEntity? lastSavedRide,
    bool? isFreeRiding,
    List<Point>? routeCorridor,
    bool clearRouteCorridor = false,
    NavigationDecisionRequest? navigationDecision,
    bool clearNavigationDecision = false,
    SuspendedRoute? suspendedRoute,
    bool clearSuspendedRoute = false,
    NavigationTarget? activeNavigationTarget,
    bool clearActiveNavigationTarget = false,
    bool? isRerouting,
  }) {
    return MapState(
      status: status ?? this.status,
      startPoint: clearStartPoint ? null : (startPoint ?? this.startPoint),
      endPoint: clearEndPoint ? null : (endPoint ?? this.endPoint),
      routeOptions: routeOptions ?? this.routeOptions,
      selectedRouteIndex: selectedRouteIndex ?? this.selectedRouteIndex,
      selectedStepIndex:
          clearSelectedStepIndex ? null : (selectedStepIndex ?? this.selectedStepIndex),
      isSearching: isSearching ?? this.isSearching,
      isRouting: isRouting ?? this.isRouting,
      isRouteActive: isRouteActive ?? this.isRouteActive,
      isSuggesting: isSuggesting ?? this.isSuggesting,
      suggestions: suggestions ?? this.suggestions,
      lastQuery: lastQuery ?? this.lastQuery,
      searchTargetIsStart: searchTargetIsStart ?? this.searchTargetIsStart,
      searchFilters: searchFilters ?? this.searchFilters,
      mapBounds: mapBounds ?? this.mapBounds,
      mapCenter: mapCenter ?? this.mapCenter,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      routePois: routePois ?? this.routePois,
      selectedPoiIndex:
          clearSelectedPoiIndex ? null : (selectedPoiIndex ?? this.selectedPoiIndex),
      isAddStopVisible: isAddStopVisible ?? this.isAddStopVisible,
      stops: stops ?? this.stops,
      searchTargetIsStop: searchTargetIsStop ?? this.searchTargetIsStop,
      routeNeedsUpdate: routeNeedsUpdate ?? this.routeNeedsUpdate,
      isGeocoding: isGeocoding ?? this.isGeocoding,
      isSelectingStopFromMap: isSelectingStopFromMap ?? this.isSelectingStopFromMap,
      error: error,
      isNavigating: isNavigating ?? this.isNavigating,
      currentSpeedKmh: clearCurrentSpeedKmh ? null : (currentSpeedKmh ?? this.currentSpeedKmh),
      rideSaved: clearRideSaved ? null : (rideSaved ?? this.rideSaved),
      // rideSaved ile aynı yaşam döngüsü: acknowledge'da birlikte temizlenir.
      lastSavedRide: clearRideSaved ? null : (lastSavedRide ?? this.lastSavedRide),
      isFreeRiding: isFreeRiding ?? this.isFreeRiding,
      routeCorridor: clearRouteCorridor
          ? const []
          : (routeCorridor ?? this.routeCorridor),
      navigationDecision: clearNavigationDecision
          ? null
          : (navigationDecision ?? this.navigationDecision),
      suspendedRoute: clearSuspendedRoute
          ? null
          : (suspendedRoute ?? this.suspendedRoute),
      activeNavigationTarget: clearActiveNavigationTarget
          ? null
          : (activeNavigationTarget ?? this.activeNavigationTarget),
      isRerouting: isRerouting ?? this.isRerouting,
    );
  }
}
