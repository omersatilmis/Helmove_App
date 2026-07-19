import 'package:flutter/foundation.dart';

import '../../domain/entities/saved_route_entity.dart';
import '../../domain/repositories/saved_route_repository.dart';
import '../datasources/saved_route_local_datasource.dart';
import '../datasources/saved_route_remote_datasource.dart';

/// Kaynak backend (`/api/saved-routes`); lokal depo yalnızca eski
/// SharedPreferences kayıtlarının tek seferlik taşınması için okunur.
class SavedRouteRepositoryImpl implements SavedRouteRepository {
  final SavedRouteRemoteDatasource _remote;
  final SavedRouteLocalDatasource _local;

  SavedRouteRepositoryImpl(this._remote, this._local);

  bool _migrationAttempted = false;

  @override
  Future<List<SavedRouteEntity>> getSavedRoutes() async {
    await _migrateLocalIfNeeded();
    return _remote.getAll();
  }

  @override
  Future<SavedRouteEntity> saveRoute(SavedRouteEntity draft) =>
      _remote.create(draft);

  @override
  Future<SavedRouteEntity> importFromGpx(SavedRouteEntity draft) =>
      _remote.importFromGpx(draft);

  @override
  Future<void> deleteRoute(int id) => _remote.delete(id);

  /// Eski lokal kayıtları backend'e taşır. Her kayıt POST sonrası lokalden
  /// tek tek düşürülür — yarıda kesilirse kalanlar sonraki açılışta taşınır,
  /// çift kayıt oluşmaz. Oturum başına bir kez denenir.
  Future<void> _migrateLocalIfNeeded() async {
    if (_migrationAttempted) return;
    _migrationAttempted = true;
    try {
      final legacy = await _local.getAllRaw();
      for (final raw in legacy) {
        await _remote.createFromLegacyJson(raw);
        final legacyId = raw['id']?.toString();
        if (legacyId != null) await _local.removeRaw(legacyId);
      }
      if (legacy.isNotEmpty) {
        debugPrint('SavedRoutes: ${legacy.length} lokal kayıt backend\'e taşındı');
      }
    } catch (e) {
      // Taşıma başarısız — kalanlar sonraki oturumda tekrar denenir.
      debugPrint('SavedRoutes: lokal taşıma hatası: $e');
    }
  }
}
