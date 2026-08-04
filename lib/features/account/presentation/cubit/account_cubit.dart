import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/core/error/error_handler.dart';
import 'package:helmove/core/utils/app_logger.dart';

import '../../data/api/account_api.dart';
import '../../data/models/account_status_model.dart';

enum AccountStatusLoad { initial, loading, ready, failure }

/// Kullanıcının son tamamladığı işlem — UI hangi ekrana geçeceğine buna bakar.
enum AccountAction { none, deactivated, deletionRequested, reactivated }

class AccountState extends Equatable {
  final AccountStatusLoad load;
  final AccountStatusModel? status;

  /// Dondurma/silme/geri yükleme isteği sürüyor mu?
  final bool isSubmitting;

  /// En son tamamlanan işlem. UI bunu tükettikten sonra [AccountAction.none]'a döner.
  final AccountAction lastAction;

  /// Sunucunun açıklaması; boşsa UI [errorCode] karşılığını gösterir.
  final String? errorMessage;
  final AppErrorCode? errorCode;

  const AccountState({
    this.load = AccountStatusLoad.initial,
    this.status,
    this.isSubmitting = false,
    this.lastAction = AccountAction.none,
    this.errorMessage,
    this.errorCode,
  });

  AccountState copyWith({
    AccountStatusLoad? load,
    AccountStatusModel? status,
    bool? isSubmitting,
    AccountAction? lastAction,
    String? errorMessage,
    AppErrorCode? errorCode,
  }) {
    return AccountState(
      load: load ?? this.load,
      status: status ?? this.status,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastAction: lastAction ?? this.lastAction,
      // Hata alanları bilinçli olarak `??` kullanmıyor: her geçişte
      // temizlenmezse eski hata yeni işlemde tekrar görünür.
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }

  @override
  List<Object?> get props => [
    load,
    status,
    isSubmitting,
    lastAction,
    errorMessage,
    errorCode,
  ];
}

/// Hesap dondurma / silme talebi / geri yükleme akışı.
class AccountCubit extends Cubit<AccountState> {
  final AccountApi _api;

  AccountCubit(this._api) : super(const AccountState());

  Future<void> loadStatus() async {
    emit(state.copyWith(load: AccountStatusLoad.loading));
    try {
      final status = await _api.getStatus();
      emit(state.copyWith(load: AccountStatusLoad.ready, status: status));
    } catch (e) {
      AppLogger.warning('AccountCubit.loadStatus failed: $e');
      emit(
        state.copyWith(
          load: AccountStatusLoad.failure,
          errorMessage: ErrorHandler.serverMessage(e),
          errorCode: ErrorHandler.codeOf(e),
        ),
      );
    }
  }

  Future<void> deactivate({String? password}) => _submit(
    () => _api.deactivate(password: password),
    AccountAction.deactivated,
  );

  Future<void> requestDeletion({
    required AccountDeletionReason reason,
    String? password,
    String? feedback,
  }) => _submit(
    () => _api.requestDeletion(
      reason: reason,
      password: password,
      feedback: feedback,
    ),
    AccountAction.deletionRequested,
  );

  Future<void> reactivate() =>
      _submit(_api.reactivate, AccountAction.reactivated);

  /// UI işlemi ele aldıktan sonra çağırır; aynı işlem iki kez tetiklenmesin.
  void consumeAction() {
    if (state.lastAction == AccountAction.none) return;
    emit(state.copyWith(lastAction: AccountAction.none));
  }

  Future<void> _submit(
    Future<AccountStatusModel?> Function() call,
    AccountAction action,
  ) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(isSubmitting: true));
    try {
      final status = await call();
      emit(
        state.copyWith(
          isSubmitting: false,
          status: status,
          load: AccountStatusLoad.ready,
          lastAction: action,
        ),
      );
    } catch (e) {
      AppLogger.warning('AccountCubit action $action failed: $e');
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: ErrorHandler.serverMessage(e),
          errorCode: ErrorHandler.codeOf(e),
        ),
      );
    }
  }
}
