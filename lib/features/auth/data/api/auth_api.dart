import 'package:dio/dio.dart';
import 'auth_endpoints.dart';
import '../dto/login_request_dto.dart';
import '../dto/login_response_dto.dart';
import '../dto/social_sign_in_request_dto.dart';
import '../dto/register_request_dto.dart';
import '../dto/register_response_dto.dart';
import '../dto/forgot_password_request_dto.dart';
import '../dto/confirm_forgot_password_request_dto.dart';
import '../dto/reset_password_request_dto.dart';
import '../dto/refresh_token_request_dto.dart';
import '../dto/revoke_token_request_dto.dart';
import '../dto/session_dto.dart';
import '../dto/send_register_otp_request_dto.dart';
import '../dto/confirm_register_request_dto.dart';
import '../../../../core/utils/app_logger.dart';
import 'package:helmove/core/error/app_exceptions.dart';
import 'package:helmove/core/error/error_handler.dart';

class AuthApi {
  final Dio _dio;

  AuthApi(this._dio);

  Future<LoginResponseDto> login(LoginRequestDto request) async {
    try {
      AppLogger.info("======== LOGIN START ========");
      AppLogger.debug("Request Data: ${request.toJson()}");

      final response = await _dio.post(
        AuthEndpoints.login,
        data: request.toJson(),
      );

      AppLogger.info("Response Status: ${response.statusCode}");
      AppLogger.debug("Response Data: ${response.data}");
      AppLogger.info("======== LOGIN END ========");

      return LoginResponseDto.fromJson(response.data);
    } on DioException catch (e) {
      AppLogger.error("======== LOGIN ERROR ========");
      AppLogger.error("Status: ${e.response?.statusCode}");
      AppLogger.error("Data: ${e.response?.data}");
      AppLogger.error("Message: ${e.message}");
      AppLogger.error("======== LOGIN END ========");

      ErrorHandler.handleApiError(e);
    } catch (e) {
      AppLogger.error("======== LOGIN UNEXPECTED ERROR ========");
      AppLogger.error("Error: $e");
      AppLogger.error("======== LOGIN END ========");
      throw ErrorHandler.asAppException(e);
    }
  }

  Future<LoginResponseDto> socialSignIn(SocialSignInRequestDto request) async {
    // Apple has a dedicated endpoint with identityToken + optional name fields
    if (request.provider.toLowerCase() == 'apple') {
      try {
        final body = <String, dynamic>{'identityToken': request.idToken};
        if (request.email != null && request.email!.isNotEmpty) {
          body['email'] = request.email;
        }
        if (request.displayName != null && request.displayName!.isNotEmpty) {
          final parts = request.displayName!.trim().split(' ');
          body['givenName'] = parts.first;
          if (parts.length > 1) body['familyName'] = parts.sublist(1).join(' ');
        }
        final response = await _dio.post(AuthEndpoints.appleLogin, data: body);
        return LoginResponseDto.fromJson(response.data);
      } on DioException catch (e) {
        ErrorHandler.handleApiError(e);
      } catch (e) {
        throw ErrorHandler.asAppException(e);
      }
    }

    // Google has a dedicated endpoint that only accepts idToken (no provider field)
    if (request.provider.toLowerCase() == 'google') {
      try {
        final response = await _dio.post(
          AuthEndpoints.googleLogin,
          data: {'idToken': request.idToken},
        );
        return LoginResponseDto.fromJson(response.data);
      } on DioException catch (e) {
        ErrorHandler.handleApiError(e);
      } catch (e) {
        throw ErrorHandler.asAppException(e);
      }
    }

    DioException? notFoundError;
    final candidatePaths = <String>[
      AuthEndpoints.socialLogin,
      ...AuthEndpoints.socialLoginFallbacks,
    ];

    for (final path in candidatePaths) {
      try {
        final response = await _dio.post(path, data: request.toJson());
        return LoginResponseDto.fromJson(response.data);
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          notFoundError = e;
          continue;
        }
        ErrorHandler.handleApiError(e);
      } catch (e) {
        throw ErrorHandler.asAppException(e);
      }
    }

    final statusCode = notFoundError?.response?.statusCode;
    // Metin UI'da hata kodundan üretilir; status kod tanılama için taşınır.
    throw ServerException('', statusCode);
  }

  Future<RegisterResponseDto> register(RegisterRequestDto request) async {
    try {
      final response = await _dio.post(
        AuthEndpoints.register,
        data: request.toJson(),
      );

      // 🔍 Debug: Backend'in döndürdüğü veriyi logla
      AppLogger.info("======== REGISTER DEBUG ========");
      AppLogger.debug("Register Response: ${response.data}");
      AppLogger.debug("Response Type: ${response.data.runtimeType}");
      AppLogger.info("================================");

      return RegisterResponseDto.fromJson(response.data);
    } on DioException catch (e) {
      // 🔍 Debug: Hata durumunda response'u logla
      AppLogger.error("======== REGISTER DIO ERROR ========");
      AppLogger.error("Status Code: ${e.response?.statusCode}");
      AppLogger.error("Response Data: ${e.response?.data}");
      AppLogger.error("====================================");

      ErrorHandler.handleApiError(e);
    } catch (e) {
      // 🔍 Debug: Beklenmedik hataları logla
      AppLogger.error("======== REGISTER UNEXPECTED ERROR ========");
      AppLogger.error("Error: $e");
      AppLogger.error("===========================================");
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Şifremi unuttum - Email'e sıfırlama linki gönderir
  Future<void> forgotPassword(ForgotPasswordRequestDto request) async {
    try {
      await _dio.post(AuthEndpoints.forgotPassword, data: request.toJson());
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Forgot password doğrulama - Token ile yeni şifre belirleme
  Future<void> confirmForgotPassword(
    ConfirmForgotPasswordRequestDto request,
  ) async {
    try {
      await _dio.post(
        AuthEndpoints.confirmForgotPassword,
        data: request.toJson(),
      );
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Şifre sıfırlama - Mevcut şifre ile yeni şifre belirleme
  Future<void> resetPassword(ResetPasswordRequestDto request) async {
    try {
      await _dio.post(AuthEndpoints.resetPassword, data: request.toJson());
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Token Yenileme
  Future<LoginResponseDto> refreshToken(RefreshTokenRequestDto request) async {
    try {
      final response = await _dio.post(
        AuthEndpoints.refreshToken,
        data: request.toJson(),
      );
      return LoginResponseDto.fromJson(response.data);
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Token İptal Etme
  Future<void> revokeToken(RevokeTokenRequestDto request) async {
    try {
      await _dio.post(AuthEndpoints.revokeToken, data: request.toJson());
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Aktif Oturumları Listeleme
  Future<List<SessionDto>> getSessions() async {
    try {
      final response = await _dio.get(AuthEndpoints.sessions);
      final data = response.data;

      if (data is Map && data['success'] == true && data['data'] is List) {
        return (data['data'] as List)
            .map((e) => SessionDto.fromJson(e))
            .toList();
      }
      // Eğer direkt liste dönüyorsa (bazı API'ler böyle yapabilir)
      if (data is List) {
        return data.map((e) => SessionDto.fromJson(e)).toList();
      }

      return [];
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Mevcut kullanıcı bilgilerini ve token'ını yeniler
  Future<LoginResponseDto> refreshCurrentUser() async {
    try {
      final response = await _dio.post(AuthEndpoints.refreshCurrentUser);
      return LoginResponseDto.fromJson(response.data);
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Kayıt OTP gönder - Formu Redis'e yazar, maile 6 haneli kod gönderir
  Future<void> sendRegisterOtp(SendRegisterOtpRequestDto request) async {
    try {
      await _dio.post(AuthEndpoints.sendRegisterOtp, data: request.toJson());
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  /// Kayıt OTP doğrula - Kodu onaylar, hesabı oluşturur
  Future<void> confirmRegister(ConfirmRegisterRequestDto request) async {
    try {
      await _dio.post(AuthEndpoints.confirmRegister, data: request.toJson());
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    } catch (e) {
      throw ErrorHandler.asAppException(e);
    }
  }

  // Logout güncellendi: İsteğe bağlı body alabilir
  Future<void> logout({RevokeTokenRequestDto? request}) async {
    try {
      await _dio.post(AuthEndpoints.logout, data: request?.toJson());
    } catch (e) {
      AppLogger.warning("Logout hatası: $e");
    }
  }

}
