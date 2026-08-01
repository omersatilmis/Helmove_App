import 'package:dio/dio.dart';

import '../models/route_comment_model.dart';
import '../models/shared_route_model.dart';
import 'package:helmove/core/error/app_exceptions.dart';

/// Paylaşılan rotalar REST uçları. Sözleşme: docs/backend_shared_routes_spec.md
class RoutesApi {
  final Dio _dio;

  RoutesApi(this._dio);

  Future<({List<SharedRouteModel> items, int total})> getSharedRoutes({
    int page = 1,
    int limit = 20,
    String sort = 'newest',
    String? query,
    double? minKm,
    double? maxKm,
    String? scope,
  }) async {
    try {
      final response = await _dio.get(
        '/api/routes',
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          if (query != null && query.isNotEmpty) 'q': query,
          if (minKm != null) 'minKm': minKm,
          if (maxKm != null) 'maxKm': maxKm,
          if (scope != null) 'scope': scope,
        },
      );
      return _parsePage(response.data);
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<List<SharedRouteModel>> getNearbyRoutes({
    required double lat,
    required double lng,
    double radiusKm = 100,
    String? scope,
  }) async {
    try {
      final response = await _dio.get(
        '/api/routes/nearby',
        queryParameters: {
          'lat': lat,
          'lng': lng,
          'radiusKm': radiusKm,
          if (scope != null) 'scope': scope,
        },
      );
      return _parsePage(response.data).items;
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<SharedRouteModel> getRouteDetail(int id) async {
    try {
      final response = await _dio.get('/api/routes/$id');
      return SharedRouteModel.fromJson(_unwrapData(response.data));
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<SharedRouteModel> shareRide({
    required int rideId,
    required String title,
    required int stars,
    String? description,
    List<String> photos = const [],
    List<String> routeTypes = const [],
    bool isPublic = true,
    bool showStats = true,
  }) async {
    try {
      final response = await _dio.post(
        '/api/routes',
        data: {
          'rideId': rideId,
          'title': title,
          'stars': stars,
          if (description != null && description.isNotEmpty)
            'description': description,
          if (photos.isNotEmpty) 'photos': photos,
          if (routeTypes.isNotEmpty) 'routeTypes': routeTypes,
          'isPublic': isPublic,
          'showStats': showStats,
        },
      );
      return SharedRouteModel.fromJson(_unwrapData(response.data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        // Metin UI'da (l10n.errAlreadyExists) üretilir.
        throw const ConflictException();
      }
      throw Exception(_parseErrorMessage(e));
    }
  }

  /// Sahibi metaveriyi düzenler (geometri değişmez). Backend güncel DTO döner.
  Future<SharedRouteModel> updateRoute(
    int id, {
    String? title,
    String? description,
    List<String>? photos,
    List<String>? routeTypes,
    bool? isPublic,
    bool? showStats,
  }) async {
    try {
      final response = await _dio.patch(
        '/api/routes/$id',
        data: {
          if (title != null) 'title': title,
          if (description != null) 'description': description,
          if (photos != null) 'photos': photos,
          if (routeTypes != null) 'routeTypes': routeTypes,
          if (isPublic != null) 'isPublic': isPublic,
          if (showStats != null) 'showStats': showStats,
        },
      );
      return SharedRouteModel.fromJson(_unwrapData(response.data));
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<void> deleteRoute(int id) async {
    try {
      await _dio.delete('/api/routes/$id');
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<void> setLike(int id, bool liked) async {
    try {
      if (liked) {
        await _dio.post('/api/routes/$id/like');
      } else {
        await _dio.delete('/api/routes/$id/like');
      }
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<({List<SharedRouteModel> items, int total})> getMyRoutes({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/api/routes/me',
        queryParameters: {'page': page, 'limit': limit},
      );
      return _parsePage(response.data);
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  // ── Yorumlar ───────────────────────────────────────────────────────────────

  Future<({List<RouteCommentModel> items, int total})> getComments(
    int routeId, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/api/routes/$routeId/comments',
        queryParameters: {'page': page, 'limit': limit},
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        return (items: <RouteCommentModel>[], total: 0);
      }
      if (body['success'] == false) {
        // Sunucu metni yoksa UI genel hata metnine düşer.
        throw ServerException(body['message']?.toString() ?? '');
      }
      final data = body['data'];
      List<dynamic> rawItems;
      int total;
      if (data is Map) {
        rawItems = data['items'] as List? ?? const [];
        total = (data['total'] as num?)?.toInt() ?? rawItems.length;
      } else if (data is List) {
        rawItems = data;
        total = data.length;
      } else {
        rawItems = const [];
        total = 0;
      }
      final items = rawItems
          .whereType<Map>()
          .map((e) => RouteCommentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return (items: items, total: total);
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<RouteCommentModel> addComment(int routeId, String text) async {
    try {
      final response = await _dio.post(
        '/api/routes/$routeId/comments',
        data: {'text': text},
      );
      return RouteCommentModel.fromJson(_unwrapData(response.data));
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<void> deleteComment(int routeId, int commentId) async {
    try {
      await _dio.delete('/api/routes/$routeId/comments/$commentId');
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  // ── Parsing ────────────────────────────────────────────────────────────────

  /// `{success, message, data}` zarfını açar; data Map döner.
  Map<String, dynamic> _unwrapData(dynamic body) {
    if (body is Map<String, dynamic>) {
      if (body['success'] == false) {
        throw Exception(body['message'] ?? 'İşlem başarısız');
      }
      final data = body['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return body; // zarfsız yanıt
    }
    throw const ServerException();
  }

  /// `{success, data: {total, items[]}}` veya `{success, data: [...]}`.
  ({List<SharedRouteModel> items, int total}) _parsePage(dynamic body) {
    if (body is! Map<String, dynamic>) return (items: <SharedRouteModel>[], total: 0);
    if (body['success'] == false) {
      throw Exception(body['message'] ?? 'Rotalar yüklenemedi');
    }
    final data = body['data'];
    List<dynamic> rawItems;
    int total;
    if (data is Map) {
      rawItems = data['items'] as List? ?? const [];
      total = (data['total'] as num?)?.toInt() ?? rawItems.length;
    } else if (data is List) {
      rawItems = data;
      total = data.length;
    } else {
      rawItems = const [];
      total = 0;
    }
    final items = rawItems
        .whereType<Map>()
        .map((e) => SharedRouteModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return (items: items, total: total);
  }

  String _parseErrorMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Bağlantı zaman aşımına uğradı.';
      case DioExceptionType.badResponse:
        final data = error.response?.data;
        if (data is Map<String, dynamic>) {
          return data['message'] ??
              data['title'] ??
              'Sunucu hatası (${error.response?.statusCode})';
        }
        return 'Sunucu hatası (${error.response?.statusCode})';
      case DioExceptionType.connectionError:
        return 'İnternet bağlantısı yok.';
      default:
        return 'Bir ağ hatası oluştu.';
    }
  }
}
