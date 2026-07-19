import '../entities/saved_route_entity.dart';

abstract class SavedRouteRepository {
  Future<List<SavedRouteEntity>> getSavedRoutes();

  /// Taslağı (id: 0) kaydeder; backend'in döndürdüğü id + routeImageUrl'lü
  /// halini döner.
  Future<SavedRouteEntity> saveRoute(SavedRouteEntity draft);

  /// GPX'ten içe aktarılan taslağı kaydeder (Plus gerektirir — sunucu
  /// yetersiz tier'da 403 döner).
  Future<SavedRouteEntity> importFromGpx(SavedRouteEntity draft);

  Future<void> deleteRoute(int id);
}
