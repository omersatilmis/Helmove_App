import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../../../core/error/app_error_code.dart';
import '../../../../core/error/error_handler.dart';
import '../../domain/entities/auth_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../profile/domain/repositories/profile_repository.dart'; // Import added
import '../../../../core/services/notification_service.dart'; // Import added
import '../../../../core/utils/app_logger.dart';
import '../../../../core/services/app_session.dart';
import '../../../../core/services/subscription_service.dart';
import '../../../../core/di/injection_container.dart' as di;

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;
  final NotificationService _notificationService; // Dependency added
  final AppSession _appSession;
  StreamSubscription<AuthEntity?>? _appSessionCurrentUserSubscription;

  AuthProvider(
    this._authRepository,
    this._profileRepository,
    this._notificationService, // Constructor updated
    this._appSession,
  ) {
    // Constructor içinde AppSession'dan gelen veriyi al
    if (_appSession.currentUser != null) {
      _currentUser = _appSession.currentUser;
    }

    _appSessionCurrentUserSubscription = _appSession.currentUserStream
        .distinct(_isSameSessionUser)
        .listen((user) {
          if (_isSameSessionUser(_currentUser, user)) return;
          _currentUser = user;
          notifyListeners();
        });
  }

  bool _isLoading = false;
  String? _errorMessage;
  AppErrorCode? _errorCode;
  AuthEntity? _currentUser;
  bool _wasNewSocialUser = false;

  bool get isLoading => _isLoading;

  /// Sunucunun kendi açıklaması. Sunucu metin göndermediyse null olur —
  /// o durumda UI [errorCode] karşılığını göstermelidir.
  String? get errorMessage => _errorMessage;

  /// Hatanın sınıfı; metin `errorCode!.text(l10n)` ile üretilir.
  AppErrorCode? get errorCode => _errorCode;

  /// Son işlem hatayla mı bitti — [errorMessage] boş olsa da doğru cevap verir.
  bool get hasError => _errorCode != null || _errorMessage != null;

  AuthEntity? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get wasNewSocialUser => _wasNewSocialUser;

  // Login
  Future<bool> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    _setLoading(true);
    clearError();

    try {
      final authEntity = await _authRepository.login(
        email,
        password,
        rememberMe: rememberMe,
      );
      _currentUser = authEntity;
      _appSession.updateSession(
        currentUserId: authEntity.id,
        currentUser: authEntity,
        token: authEntity.token,
      );

      // --- NON-BLOCKING POST-LOGIN SYNC ---
      // RevenueCat & Notification sync calls are now non-blocking
      // to ensure the user can enter the app immediately even if these fail.
      unawaited(() async {
        final subscriptionService = di.sl<SubscriptionService>();
        try {
          await subscriptionService.logIn(authEntity.id.toString());
          await subscriptionService.syncWithBackend();
        } catch (e) {
          AppLogger.error("Post-login subscription sync failed: $e");
          try {
            await subscriptionService.getBackendStatus();
          } catch (statusError) {
            AppLogger.warning(
              'Post-login subscription status fallback failed: $statusError',
            );
          }
        }
        try {
          await _notificationService.ensureInitialized();
          await _notificationService.login(authEntity.id.toString());
        } catch (e) {
          AppLogger.error("Post-login notification sync failed: $e");
        }
      }());

      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  Future<bool> socialSignIn({
    required String provider,
    required String idToken,
    String? accessToken,
    String? authorizationCode,
    String? email,
    String? displayName,
    bool rememberMe = true,
  }) async {
    _setLoading(true);
    clearError();

    try {
      final authEntity = await _authRepository.socialSignIn(
        provider: provider,
        idToken: idToken,
        accessToken: accessToken,
        authorizationCode: authorizationCode,
        email: email,
        displayName: displayName,
        rememberMe: rememberMe,
      );

      _currentUser = authEntity;
      _wasNewSocialUser = authEntity.isNewUser;
      _appSession.updateSession(
        currentUserId: authEntity.id,
        currentUser: authEntity,
        token: authEntity.token,
      );

      // --- NON-BLOCKING POST-LOGIN SYNC ---
      unawaited(() async {
        final subscriptionService = di.sl<SubscriptionService>();
        try {
          await subscriptionService.logIn(authEntity.id.toString());
          await subscriptionService.syncWithBackend();
        } catch (e) {
          AppLogger.error("Post-social-login subscription sync failed: $e");
          try {
            await subscriptionService.getBackendStatus();
          } catch (statusError) {
            AppLogger.warning(
              'Post-social-login subscription status fallback failed: $statusError',
            );
          }
        }
        try {
          await _notificationService.ensureInitialized();
          await _notificationService.login(authEntity.id.toString());
        } catch (e) {
          AppLogger.error("Post-social-login notification sync failed: $e");
        }
      }());

      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Register
  Future<bool> register({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    _setLoading(true);
    clearError();

    try {
      await _authRepository.register(
        username: username,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Kayıt OTP gönder
  Future<bool> sendRegisterOtp({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    _setLoading(true);
    clearError();
    try {
      await _authRepository.sendRegisterOtp(
        username: username,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Kayıt OTP doğrula
  Future<bool> confirmRegister({
    required String email,
    required String code,
  }) async {
    _setLoading(true);
    clearError();
    try {
      await _authRepository.confirmRegister(email: email, code: code);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Şifremi Unuttum
  Future<bool> forgotPassword(String email) async {
    _setLoading(true);
    clearError();

    try {
      await _authRepository.forgotPassword(email);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Şifremi Unuttum Onayı (OTP kodu ile)
  Future<bool> confirmForgotPassword({
    required String email,
    required String code,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    _setLoading(true);
    clearError();

    try {
      await _authRepository.confirmForgotPassword(
        email: email,
        code: code,
        newPassword: newPassword,
        confirmNewPassword: confirmNewPassword,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Şifre Sıfırlama
  Future<bool> resetPassword({
    required String email,
    required String currentPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    _setLoading(true);
    clearError();

    try {
      await _authRepository.resetPassword(
        email: email,
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmNewPassword: confirmNewPassword,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    _setLoading(true);
    try {
      await _authRepository.logout();
      _currentUser = null; // Kullanıcı bilgisini temizle
      _appSession.clearSession();

      // Firebase Logout
      await _notificationService.logout();

      // Singleton önbelleklerini temizle - yeni kullanıcı için taze veri
      await di.resetOnLogout();
    } catch (e) {
      // Logout hatası olsa bile token silineceği için kullanıcı çıkmış sayılır
      AppLogger.warning("Logout provider error: $e");
    } finally {
      _setLoading(false);
    }
  }

  // Refresh Current User
  Future<bool> refreshCurrentUser() async {
    _setLoading(true);
    clearError();

    try {
      final authEntity = await _authRepository.refreshCurrentUser();
      _currentUser = authEntity;
      _appSession.updateSession(
        currentUserId: authEntity.id,
        currentUser: authEntity,
        token: authEntity.token,
      );

      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    }
  }

  // Auth check
  Future<bool> checkAuthStatus() async {
    // 0. Check in-memory state first (Sync check)
    if (_currentUser != null) return true;
    if (_appSession.currentUser != null) {
      _currentUser = _appSession.currentUser;
      return true;
    }

    final isLoggedIn = await _authRepository.isLoggedIn();

    if (isLoggedIn) {
      if (_currentUser == null) {
        // 1. Try to get from local storage
        final persistedUser = await _authRepository.getPersistedUser();

        if (persistedUser != null && persistedUser.id != 0) {
          _currentUser = persistedUser;
          _appSession.updateSession(
            currentUserId: persistedUser.id,
            currentUser: persistedUser,
            token: persistedUser.token,
          );
          _syncSubscriptionIdentityNonBlocking();
          // IMPORTANT: notifyListeners() skipped here because this is often called during build or navigation
        } else {
          // 2. If local storage is empty or invalid, fetch from API
          try {
            AppLogger.info(
              "Persisted user invalid or empty, fetching profile...",
            );
            final profile = await _profileRepository.getMyProfile();

            _currentUser = AuthEntity(
              id: profile.id,
              username: profile.username,
              email: profile.email,
              token: await _authRepository.getAuthToken() ?? '',
              firstName: profile.firstName,
              lastName: profile.lastName,
              profileImageUrl: profile.profileImageUrl,
              tier: profile.tier,
            );

            // 3. Save to local storage for next time if ID is valid
            if (_currentUser!.id != 0) {
              await _authRepository.savePersistedUser(
                _currentUser!.id,
                _currentUser!.username,
                email: _currentUser!.email,
                firstName: _currentUser!.firstName,
                lastName: _currentUser!.lastName,
                profileImageUrl: _currentUser!.profileImageUrl,
                tier: _currentUser!.tier,
              );

              _appSession.updateSession(
                currentUserId: _currentUser!.id,
                currentUser: _currentUser,
                token: _currentUser!.token,
              );

              _syncSubscriptionIdentityNonBlocking();
              _syncNotificationIdentityNonBlocking();
            }
          } catch (e) {
            AppLogger.error("Failed to fetch profile on auth check: $e");
          }
        }

        _syncNotificationIdentityNonBlocking();
      }
    } else {
      if (_currentUser != null) {
        _currentUser = null;
        _appSession.clearSession();
        notifyListeners();
      }
    }
    return isLoggedIn;
  }

  // Yardımcı Metodlar
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Ham hatayı sınıflandırıp saklar.
  ///
  /// Eskiden `e.toString()` saklanıyordu; sunucu metin göndermediğinde
  /// [AppException.toString] hata kodunun adını ("serverError") döndürdüğü için
  /// kullanıcı bu ham kodu görüyordu. Artık metin ve kod ayrı taşınır.
  void _setError(Object error) {
    final exception = ErrorHandler.asAppException(error);
    _errorCode = exception.code;
    _errorMessage = exception.message.isEmpty ? null : exception.message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();
  }

  void _syncNotificationIdentityNonBlocking() {
    final userId = _currentUser?.id;
    if (userId == null || userId <= 0) {
      return;
    }

    unawaited(() async {
      await _notificationService.ensureInitialized();
      await _notificationService.login(userId.toString());
    }());
  }

  void _syncSubscriptionIdentityNonBlocking() {
    final userId = _currentUser?.id;
    if (userId == null || userId <= 0) {
      return;
    }

    unawaited(() async {
      final subscriptionService = di.sl<SubscriptionService>();
      try {
        await subscriptionService.logIn(userId.toString());
        await subscriptionService.syncWithBackend();
      } catch (e) {
        AppLogger.error("Subscription identity sync failed: $e");
        try {
          await subscriptionService.getBackendStatus();
        } catch (statusError) {
          AppLogger.warning(
            'Subscription identity status fallback failed: $statusError',
          );
        }
      }
    }());
  }

  static bool _isSameSessionUser(AuthEntity? previous, AuthEntity? next) {
    return previous?.id == next?.id &&
        previous?.token == next?.token &&
        previous?.tierIndex == next?.tierIndex &&
        previous?.profileImageUrl == next?.profileImageUrl &&
        previous?.username == next?.username &&
        previous?.email == next?.email &&
        previous?.firstName == next?.firstName &&
        previous?.lastName == next?.lastName;
  }

  @override
  void dispose() {
    _appSessionCurrentUserSubscription?.cancel();
    super.dispose();
  }
}
