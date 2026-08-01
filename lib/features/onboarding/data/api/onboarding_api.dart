import 'package:dio/dio.dart';

import '../models/onboarding_slide_model.dart';

/// Açılış kartları REST ucu. Kartlar login'den önce gösterildiği için
/// endpoint anonim erişime açıktır.
class OnboardingApi {
  final Dio _dio;

  OnboardingApi(this._dio);

  /// Aktif tanıtım kartlarını sıralı döner.
  ///
  /// Ağ hatasında istisna fırlatır; çağıran taraf gömülü fallback kartlara düşer.
  Future<List<OnboardingSlideModel>> getSlides() async {
    try {
      final response = await _dio.get('/api/onboarding/slides');
      return _parseList(response.data);
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  List<OnboardingSlideModel> _parseList(dynamic body) {
    if (body is! Map<String, dynamic>) return const [];

    if (body['success'] == false) {
      throw Exception(body['message'] ?? 'Açılış kartları yüklenemedi');
    }

    final data = body['data'];
    final rawItems = data is List ? data : const [];

    return rawItems
        .whereType<Map>()
        .map((e) => OnboardingSlideModel.fromJson(Map<String, dynamic>.from(e)))
        .where((m) => m.lightImageUrl.isNotEmpty)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  String _parseErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return e.message ?? 'Açılış kartları yüklenemedi';
  }
}
