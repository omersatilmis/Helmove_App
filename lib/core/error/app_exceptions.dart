// Typed Application Exceptions
//
// [message] yalnızca SUNUCUDAN gelen açıklamayı taşır; boş olabilir.
// Kullanıcıya gösterilecek metin, [code] üzerinden UI'da (AppErrorCodeL10n)
// üretilir — data katmanının BuildContext'i yoktur, dile karar veremez.

import 'package:helmove/core/error/app_error_code.dart';

/// Tüm uygulama hatalarının ortak yüzü: sınıflandırılmış [code] + opsiyonel
/// sunucu metni.
abstract class AppException implements Exception {
  /// Sunucudan gelen açıklama. Boşsa UI [code] karşılığını gösterir.
  final String message;

  /// Hatanın sınıfı — çeviri bunun üzerinden yapılır.
  AppErrorCode get code;

  const AppException([this.message = '']);

  @override
  String toString() => message.isEmpty ? code.name : message;
}

/// Ağ bağlantısı hatası
class NetworkException extends AppException {
  const NetworkException([super.message]);

  @override
  AppErrorCode get code => AppErrorCode.noConnection;
}

/// Sunucu hatası (5xx)
class ServerException extends AppException {
  final int? statusCode;
  const ServerException([super.message, this.statusCode]);

  @override
  AppErrorCode get code => AppErrorCode.serverError;
}

/// Doğrulama hatası (400, 422)
class ValidationException extends AppException {
  final Map<String, dynamic>? errors;
  const ValidationException([super.message, this.errors]);

  @override
  AppErrorCode get code => AppErrorCode.invalidInput;
}

/// Yetkilendirme hatası (401, 403)
class AuthException extends AppException {
  const AuthException([super.message]);

  @override
  AppErrorCode get code => AppErrorCode.unauthorized;
}

/// Kaynak bulunamadı (404)
class NotFoundException extends AppException {
  const NotFoundException([super.message]);

  @override
  AppErrorCode get code => AppErrorCode.notFound;
}

/// Çakışma (409) — kaynak zaten var.
class ConflictException extends AppException {
  const ConflictException([super.message]);

  @override
  AppErrorCode get code => AppErrorCode.alreadyExists;
}
