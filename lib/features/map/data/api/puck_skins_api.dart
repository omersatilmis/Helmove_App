import 'package:dio/dio.dart';

import '../models/puck_skin_model.dart';

/// Harita puck varyantları REST uçları.
class PuckSkinsApi {
  final Dio _dio;

  PuckSkinsApi(this._dio);

  /// Aktif katalog + kullanıcının seçili puck key'i.
  Future<({List<PuckSkinModel> skins, String? selectedKey})> getCatalog() async {
    try {
      final response = await _dio.get('/api/puck-skins');
      return _parseCatalog(response.data);
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  /// Kullanıcının puck seçimini kaydeder. [key] null ise varsayılana döner.
  Future<void> updateSelection(String? key) async {
    try {
      await _dio.put('/api/puck-skins/selection', data: {'key': key});
    } on DioException catch (e) {
      throw Exception(_parseErrorMessage(e));
    }
  }

  ({List<PuckSkinModel> skins, String? selectedKey}) _parseCatalog(dynamic body) {
    if (body is! Map<String, dynamic>) {
      return (skins: <PuckSkinModel>[], selectedKey: null);
    }

    if (body['success'] == false) {
      throw Exception(body['message'] ?? 'Puck kataloğu yüklenemedi');
    }

    final data = body['data'];
    if (data is! Map) return (skins: <PuckSkinModel>[], selectedKey: null);

    final rawSkins = data['skins'] as List? ?? const [];
    final skins = rawSkins
        .whereType<Map>()
        .map((e) => PuckSkinModel.fromJson(Map<String, dynamic>.from(e)))
        .where((m) => m.key.isNotEmpty && m.imageUrl.isNotEmpty)
        .toList();

    return (skins: skins, selectedKey: data['selectedKey']?.toString());
  }

  String _parseErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return e.message ?? 'Puck işlemi başarısız';
  }
}
