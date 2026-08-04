import 'package:dio/dio.dart';
import 'package:helmove/core/error/error_handler.dart';

import '../models/account_status_model.dart';

/// `api/account/...` uçları — hesap dondurma, silme talebi, geri yükleme.
///
/// Hatalar [ErrorHandler.handleApiError] ile tipli exception'a çevrilir; düz
/// `Exception(mesaj)` fırlatmak sunucunun açıklamasını yolda kaybettiriyor.
class AccountApi {
  final Dio _dio;

  AccountApi(this._dio);

  Future<AccountStatusModel?> getStatus() async {
    try {
      final response = await _dio.get('/api/account/status');
      return _parse(response.data);
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }

  /// Hesabı dondurur — veri silinmez, silme randevusu oluşmaz.
  Future<AccountStatusModel?> deactivate({String? password}) async {
    try {
      final response = await _dio.post(
        '/api/account/deactivate',
        data: {'password': ?password},
      );
      return _parse(response.data);
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }

  /// Silme talebi oluşturur; hesap hemen donar, veri bekleme süresi sonunda silinir.
  Future<AccountStatusModel?> requestDeletion({
    required AccountDeletionReason reason,
    String? password,
    String? feedback,
  }) async {
    try {
      final response = await _dio.post(
        '/api/account/deletion',
        data: {
          'password': ?password,
          'reason': reason.wireName,
          'feedback': ?feedback,
          // Sunucu da kontrol ediyor; tek bir istemci hatası hesabı silmesin.
          'confirmPermanentDeletion': true,
        },
      );
      return _parse(response.data);
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }

  /// Dondurmayı ve varsa silme talebini iptal eder.
  Future<AccountStatusModel?> reactivate() async {
    try {
      final response = await _dio.post('/api/account/reactivate');
      return _parse(response.data);
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }

  AccountStatusModel? _parse(dynamic body) {
    final data = body is Map ? body['data'] : null;
    if (data is! Map) return null;
    return AccountStatusModel.tryParse(Map<String, dynamic>.from(data));
  }
}
