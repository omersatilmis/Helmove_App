import 'package:dio/dio.dart';

import '../../domain/entities/saved_route_entity.dart';
import 'package:helmove/core/error/app_exceptions.dart';

/// `/api/saved-routes` REST uçları (Docs/SavedRoutes-API.md).
/// Yanıtlar HAM JSON'dur — ServiceResponse zarfı YOK (`/api/rides` stili).
class SavedRouteRemoteDatasource {
  final Dio _dio;

  SavedRouteRemoteDatasource(this._dio);

  Future<List<SavedRouteEntity>> getAll({int page = 1, int limit = 50}) async {
    try {
      final response = await _dio.get(
        '/api/saved-routes',
        queryParameters: {'page': page, 'limit': limit},
      );
      final body = response.data;
      final items = body is Map<String, dynamic>
          ? (body['items'] as List? ?? const [])
          : const [];
      return items
          .whereType<Map>()
          .map((e) => SavedRouteEntity.fromApi(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e, 'Kayıtlı rotalar alınamadı'));
    }
  }

  /// Taslağı kaydeder; backend id + routeImageUrl'lü objeyi döner.
  Future<SavedRouteEntity> create(SavedRouteEntity draft) async {
    try {
      final response = await _dio.post(
        '/api/saved-routes',
        data: draft.toCreateJson(),
      );
      final body = response.data;
      if (body is Map<String, dynamic>) {
        return SavedRouteEntity.fromApi(body);
      }
      throw const ServerException();
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e, 'Rota kaydedilemedi'));
    }
  }

  /// GPX'ten gelen taslağı kaydeder.
  ///
  /// Ayrı uçtur: `POST /api/saved-routes` planlayıcıdan kayıt için ücretsiz
  /// kalmalı, GPX içe aktarma ise Plus gerektirir. Bariyer sunucudadır —
  /// yetersiz tier'da 403 döner ve mesajı kullanıcıya gösterilir.
  Future<SavedRouteEntity> importFromGpx(SavedRouteEntity draft) async {
    try {
      final response = await _dio.post(
        '/api/saved-routes/import',
        data: draft.toCreateJson(),
      );
      final body = response.data;
      if (body is Map<String, dynamic>) {
        return SavedRouteEntity.fromApi(body);
      }
      throw const ServerException();
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception(
          _parseErrorMessage(
            e,
            'GPX rota içe aktarma Plus aboneliği gerektirir.',
          ),
        );
      }
      throw Exception(_parseErrorMessage(e, 'Rota içe aktarılamadı'));
    }
  }

  /// Eski lokal kaydı (SharedPreferences formatı) backend'e taşır.
  /// Legacy key'ler: startLabel/endLabel, stops[{lat,lng,label}],
  /// routeGeometry, distanceMeters, durationSeconds.
  Future<SavedRouteEntity> createFromLegacyJson(Map<String, dynamic> j) {
    final stops = (j['stops'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => SavedRouteStop(
              lat: (e['lat'] as num?)?.toDouble() ?? 0,
              lng: (e['lng'] as num?)?.toDouble() ?? 0,
              label: e['label'] as String?,
            ))
        .toList();
    final draft = SavedRouteEntity(
      id: 0,
      startLabel: j['startLabel'] as String? ?? '',
      startLat: (j['startLat'] as num?)?.toDouble() ?? 0,
      startLng: (j['startLng'] as num?)?.toDouble() ?? 0,
      endLabel: j['endLabel'] as String? ?? '',
      endLat: (j['endLat'] as num?)?.toDouble() ?? 0,
      endLng: (j['endLng'] as num?)?.toDouble() ?? 0,
      stops: stops,
      routeGeometry: j['routeGeometry'] as String? ?? '',
      distanceMeters: (j['distanceMeters'] as num?)?.toDouble() ?? 0,
      durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
      savedAt: DateTime.now(),
    );
    return create(draft);
  }

  Future<void> delete(int id) async {
    try {
      await _dio.delete('/api/saved-routes/$id');
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e, 'Rota silinemedi'));
    }
  }

  String _parseErrorMessage(DioException error, String fallback) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Bağlantı zaman aşımına uğradı.';
      case DioExceptionType.badResponse:
        final data = error.response?.data;
        if (data is Map<String, dynamic>) {
          return data['message']?.toString() ??
              data['title']?.toString() ??
              '$fallback (${error.response?.statusCode})';
        }
        return '$fallback (${error.response?.statusCode})';
      case DioExceptionType.connectionError:
        return 'İnternet bağlantısı yok.';
      default:
        return fallback;
    }
  }
}
