import 'package:dio/dio.dart';
import 'package:helmove/core/error/error_handler.dart';

import '../models/group_ride_message_model.dart';

/// `api/GroupRide/{rideId}/messages` uçları.
///
/// Hatalar [ErrorHandler.handleApiError] ile tipli exception'a çevrilir —
/// düz `Exception(mesaj)` fırlatmak sunucu metnini yolda kaybettiriyor.
class GroupRideChatApi {
  final Dio _dio;

  GroupRideChatApi(this._dio);

  /// Sohbet geçmişi, eskiden yeniye sıralı.
  /// [beforeId] verilirse o mesajdan eskiler döner (yukarı kaydırma).
  Future<List<GroupRideMessageModel>> getMessages(
    int rideId, {
    int? beforeId,
    int limit = 50,
  }) async {
    try {
      final response = await _dio.get(
        '/api/GroupRide/$rideId/messages',
        queryParameters: {'beforeId': ?beforeId, 'limit': limit},
      );
      final data = response.data['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((e) => GroupRideMessageModel.tryParse(Map<String, dynamic>.from(e)))
          .whereType<GroupRideMessageModel>()
          .toList();
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }

  Future<GroupRideMessageModel?> sendMessage(int rideId, String content) async {
    try {
      final response = await _dio.post(
        '/api/GroupRide/$rideId/messages',
        data: {'content': content},
      );
      final data = response.data['data'];
      if (data is! Map) return null;
      return GroupRideMessageModel.tryParse(Map<String, dynamic>.from(data));
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }
}
