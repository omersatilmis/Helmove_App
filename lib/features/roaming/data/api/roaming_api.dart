import 'package:dio/dio.dart';

import '../../../../core/services/models/roam_payloads.dart';
import '../models/roam_settings_model.dart';

/// Gezinti Modu REST uçları. SignalR (callhub Roam*) gerçek zamanlı kanalın
/// yanında snapshot/ayar için kullanılır.
class RoamingApi {
  final Dio _dio;

  RoamingApi(this._dio);

  /// Yakındaki gezinti modundaki sürücüler (konumlar sunucuda snap'li).
  Future<List<RoamRiderPayload>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    try {
      final response = await _dio.get(
        '/api/roam/nearby',
        queryParameters: {'lat': lat, 'lng': lng, 'radiusKm': radiusKm},
      );
      final body = response.data;
      if (body is Map<String, dynamic> && body['success'] == false) {
        throw Exception(body['message'] ?? 'Yakındaki sürücüler yüklenemedi');
      }
      final List<dynamic> data = body is Map<String, dynamic>
          ? (body['data'] as List? ?? const [])
          : const [];
      final riders = <RoamRiderPayload>[];
      for (final item in data) {
        if (item is! Map) continue;
        final rider = RoamRiderPayload.tryParse(
          Map<String, dynamic>.from(item),
        );
        if (rider != null) riders.add(rider);
      }
      return riders;
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<RoamSettingsModel> getSettings() async {
    try {
      final response = await _dio.get('/api/roam/settings');
      final body = response.data;
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is Map) {
        return RoamSettingsModel.fromJson(Map<String, dynamic>.from(data));
      }
      return const RoamSettingsModel();
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<RoamSettingsModel> updateSettings(RoamSettingsModel settings) async {
    try {
      final response = await _dio.put(
        '/api/roam/settings',
        data: settings.toJson(),
      );
      final body = response.data;
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is Map) {
        return RoamSettingsModel.fromJson(Map<String, dynamic>.from(data));
      }
      return settings;
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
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
