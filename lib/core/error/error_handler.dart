import 'package:dio/dio.dart';
import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/core/error/app_exceptions.dart';

/// Ham hataları sınıflandırır.
///
/// Kullanıcı metni ÜRETMEZ — data/core katmanının [BuildContext]'i yoktur ve
/// aktif dili bilemez. Sınıflandırma ([AppErrorCode]) ve varsa sunucunun kendi
/// açıklaması döner; çeviriyi UI `AppErrorCodeL10n` ile yapar.
class ErrorHandler {
  const ErrorHandler._();

  /// Hatanın sınıfı.
  static AppErrorCode codeOf(Object error) {
    if (error is AppException) return error.code;

    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return AppErrorCode.timeout;
        case DioExceptionType.connectionError:
          return AppErrorCode.serverUnreachable;
        case DioExceptionType.cancel:
          return AppErrorCode.cancelled;
        case DioExceptionType.badResponse:
          return _codeForStatus(error.response?.statusCode);
        default:
          return AppErrorCode.unknown;
      }
    }

    return AppErrorCode.unknown;
  }

  /// HTTP durum kodu (varsa) — UI tanılama amaçlı gösterebilir.
  static int? statusOf(Object error) {
    if (error is ServerException) return error.statusCode;
    if (error is DioException) return error.response?.statusCode;
    return null;
  }

  /// Sunucunun kendi açıklaması. Yoksa boş string.
  ///
  /// Bu metin backend'in dilindedir; uygulama onu çevirmez, olduğu gibi
  /// gösterir. Boş dönerse UI [codeOf] karşılığını kullanmalıdır.
  static String serverMessage(Object error) {
    if (error is AppException) return error.message;
    if (error is DioException) return _parseResponse(error.response?.data);
    return '';
  }

  /// Herhangi bir hatayı sınıflandırılmış [AppException]'a çevirir.
  ///
  /// `throw Exception(getErrorMessage(e))` kalıbının yerini alır: eskiden hata
  /// düz metne çevrilince tür bilgisi kayboluyordu ve UI dile göre metin
  /// üretemiyordu. Burada kod korunur, çeviri UI'a bırakılır.
  static AppException asAppException(Object error) {
    if (error is AppException) return error;

    final message = serverMessage(error);
    return switch (codeOf(error)) {
      AppErrorCode.noConnection ||
      AppErrorCode.serverUnreachable ||
      AppErrorCode.timeout ||
      AppErrorCode.cancelled => NetworkException(message),
      AppErrorCode.invalidInput => ValidationException(message),
      AppErrorCode.unauthorized => AuthException(message),
      AppErrorCode.notFound => NotFoundException(message),
      AppErrorCode.alreadyExists => ConflictException(message),
      AppErrorCode.serverError ||
      AppErrorCode.unknown => ServerException(message, statusOf(error)),
    };
  }

  /// API hatalarını typed exception'a çevirir.
  static Never handleApiError(DioException error) {
    final statusCode = error.response?.statusCode;
    final message = _parseResponse(error.response?.data);

    switch (_codeForStatus(statusCode)) {
      case AppErrorCode.invalidInput:
        throw ValidationException(message);
      case AppErrorCode.unauthorized:
        throw AuthException(message);
      case AppErrorCode.notFound:
        throw NotFoundException(message);
      case AppErrorCode.alreadyExists:
        throw ConflictException(message);
      default:
        throw ServerException(message, statusCode);
    }
  }

  static AppErrorCode _codeForStatus(int? statusCode) {
    if (statusCode == null) return AppErrorCode.unknown;
    return switch (statusCode) {
      400 || 422 => AppErrorCode.invalidInput,
      401 || 403 => AppErrorCode.unauthorized,
      404 => AppErrorCode.notFound,
      409 => AppErrorCode.alreadyExists,
      >= 500 => AppErrorCode.serverError,
      _ => AppErrorCode.unknown,
    };
  }

  /// Backend'in yaygın hata gövdelerinden açıklamayı çıkarır.
  ///
  /// Desteklenen biçimler: düz string, `{message|error|detail|description}`,
  /// `{errors: {...} | [...]}` ve ASP.NET Identity'nin döndürdüğü
  /// `[{description: ...}, ...]` listesi.
  static String _parseResponse(Object? data) {
    if (data == null) return '';
    if (data is String) return data;

    if (data is List) {
      if (data.isEmpty) return '';
      final first = data.first;
      return first is Map ? _fromMap(first) : first.toString();
    }

    if (data is! Map) return '';

    final direct = _fromMap(data);
    if (direct.isNotEmpty) return direct;

    // ASP.NET model doğrulaması: {"errors": {"Password": ["...", "..."]}}
    final errors = data['errors'];
    if (errors is Map) {
      return errors.values
          .map((v) => v is List ? v.join(' ') : v.toString())
          .where((text) => text.isNotEmpty)
          .join('\n');
    }
    if (errors is List) return errors.join('\n');

    return '';
  }

  static String _fromMap(Map<dynamic, dynamic> data) {
    for (final key in const ['message', 'error', 'detail', 'description']) {
      final value = data[key];
      if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }
}
