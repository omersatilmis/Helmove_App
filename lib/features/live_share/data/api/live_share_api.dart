import 'package:dio/dio.dart';

/// `POST /api/live-share/sessions` yanıtı — bkz. `docs/backend_live_share_spec.md`.
class LiveShareSession {
  final int sessionId;
  final String token;

  const LiveShareSession({required this.sessionId, required this.token});

  factory LiveShareSession.fromJson(Map<String, dynamic> json) {
    return LiveShareSession(
      sessionId: (json['sessionId'] ?? json['SessionId'] ?? 0) as int,
      token: (json['token'] ?? json['Token'] ?? '') as String,
    );
  }
}

/// Canlı konum paylaşımı REST çağrıları — voice_session_api.dart deseni.
/// Backend henüz hazır değil; `docs/backend_live_share_spec.md` sözleşmesi.
class LiveShareApi {
  final Dio _dio;

  LiveShareApi(this._dio);

  Future<LiveShareSession> createSession() async {
    try {
      final response = await _dio.post('/api/live-share/sessions');
      final data = response.data;
      final map = data is Map<String, dynamic>
          ? (data['data'] is Map<String, dynamic>
                ? data['data'] as Map<String, dynamic>
                : data)
          : <String, dynamic>{};
      return LiveShareSession.fromJson(map);
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  Future<void> endSession(int sessionId) async {
    try {
      await _dio.post('/api/live-share/sessions/$sessionId/end');
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  String _parseErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['message'] is String) {
      return data['message'] as String;
    }
    return e.message ?? 'Bilinmeyen hata';
  }
}
