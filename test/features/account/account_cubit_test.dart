import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/core/error/app_exceptions.dart';
import 'package:helmove/features/account/data/api/account_api.dart';
import 'package:helmove/features/account/data/models/account_status_model.dart';
import 'package:helmove/features/account/presentation/cubit/account_cubit.dart';

/// Ağ katmanının yerine geçen sahte API.
///
/// Projede mock kütüphanesi yok; [AccountApi] alt sınıflanıyor. Dio örneği
/// yalnızca super çağrısını beslemek için var, hiçbir istek yapılmıyor.
class _FakeAccountApi extends AccountApi {
  _FakeAccountApi() : super(Dio());

  AccountStatusModel? statusToReturn;
  Object? errorToThrow;

  int deactivateCalls = 0;
  int reactivateCalls = 0;
  int deletionCalls = 0;

  AccountDeletionReason? lastReason;
  String? lastPassword;
  String? lastFeedback;

  /// Çağrı sırasında beklemek isteyen testler bunu doldurur.
  Future<void>? gate;

  Future<AccountStatusModel?> _respond() async {
    if (gate != null) await gate;
    if (errorToThrow != null) throw errorToThrow!;
    return statusToReturn;
  }

  @override
  Future<AccountStatusModel?> getStatus() => _respond();

  @override
  Future<AccountStatusModel?> deactivate({String? password}) {
    deactivateCalls++;
    lastPassword = password;
    return _respond();
  }

  @override
  Future<AccountStatusModel?> requestDeletion({
    required AccountDeletionReason reason,
    String? password,
    String? feedback,
  }) {
    deletionCalls++;
    lastReason = reason;
    lastPassword = password;
    lastFeedback = feedback;
    return _respond();
  }

  @override
  Future<AccountStatusModel?> reactivate() {
    reactivateCalls++;
    return _respond();
  }
}

const _healthy = AccountStatusModel(
  isDeactivated: false,
  isDeletionScheduled: false,
  gracePeriodDays: 30,
  hasActiveSubscription: false,
  hasPassword: true,
);

const _frozen = AccountStatusModel(
  isDeactivated: true,
  isDeletionScheduled: true,
  gracePeriodDays: 30,
  daysUntilDeletion: 30,
  hasActiveSubscription: false,
  hasPassword: true,
);

void main() {
  late _FakeAccountApi api;
  late AccountCubit cubit;

  setUp(() {
    api = _FakeAccountApi();
    cubit = AccountCubit(api);
  });

  tearDown(() => cubit.close());

  group('loadStatus', () {
    test('başarılı yanıt ready durumuna geçirir', () async {
      api.statusToReturn = _healthy;

      await cubit.loadStatus();

      expect(cubit.state.load, AccountStatusLoad.ready);
      expect(cubit.state.status, _healthy);
      expect(cubit.state.errorCode, isNull);
    });

    test('hata failure durumuna geçirir ve sunucu metnini korur', () async {
      api.errorToThrow = NotFoundException('Kullanıcı bulunamadı.');

      await cubit.loadStatus();

      expect(cubit.state.load, AccountStatusLoad.failure);
      expect(cubit.state.errorMessage, 'Kullanıcı bulunamadı.');
      expect(cubit.state.errorCode, AppErrorCode.notFound);
    });
  });

  group('deactivate', () {
    test('şifreyi iletir ve deactivated eylemini yayınlar', () async {
      api.statusToReturn = _frozen;

      await cubit.deactivate(password: 'gizli');

      expect(api.deactivateCalls, 1);
      expect(api.lastPassword, 'gizli');
      expect(cubit.state.lastAction, AccountAction.deactivated);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('hatada eylem yayınlanmaz', () async {
      api.errorToThrow = ValidationException('Şifre hatalı.');

      await cubit.deactivate(password: 'yanlis');

      // Eylem yayınlansaydı UI kullanıcıyı boş yere çıkışa yollardı.
      expect(cubit.state.lastAction, AccountAction.none);
      expect(cubit.state.errorMessage, 'Şifre hatalı.');
      expect(cubit.state.isSubmitting, isFalse);
    });
  });

  group('requestDeletion', () {
    test('gerekçe ve açıklamayı iletir', () async {
      api.statusToReturn = _frozen;

      await cubit.requestDeletion(
        reason: AccountDeletionReason.tooExpensive,
        password: 'gizli',
        feedback: 'Yıllık plan bana pahalı geldi',
      );

      expect(api.deletionCalls, 1);
      expect(api.lastReason, AccountDeletionReason.tooExpensive);
      expect(api.lastFeedback, 'Yıllık plan bana pahalı geldi');
      expect(cubit.state.lastAction, AccountAction.deletionRequested);
      expect(cubit.state.status?.isDeletionScheduled, isTrue);
    });
  });

  test('reactivate eylemi yayınlar', () async {
    api.statusToReturn = _healthy;

    await cubit.reactivate();

    expect(api.reactivateCalls, 1);
    expect(cubit.state.lastAction, AccountAction.reactivated);
  });

  test('istek sürerken ikinci çağrı yok sayılır', () async {
    // Çift dokunuş iki silme talebi göndermemeli.
    final gate = Completer<void>();
    api.gate = gate.future;
    api.statusToReturn = _frozen;

    final first = cubit.deactivate(password: 'gizli');
    final second = cubit.deactivate(password: 'gizli');

    gate.complete();
    await Future.wait([first, second]);

    expect(api.deactivateCalls, 1);
  });

  test('consumeAction eylemi bir kez tükettirir', () async {
    api.statusToReturn = _frozen;
    await cubit.deactivate(password: 'gizli');
    expect(cubit.state.lastAction, AccountAction.deactivated);

    cubit.consumeAction();

    // Aksi hâlde her yeniden çizimde çıkış akışı tekrar tetiklenirdi.
    expect(cubit.state.lastAction, AccountAction.none);
  });

  test('yeni istek önceki hatayı temizler', () async {
    api.errorToThrow = ValidationException('Şifre hatalı.');
    await cubit.deactivate(password: 'yanlis');
    expect(cubit.state.errorMessage, isNotNull);

    api.errorToThrow = null;
    api.statusToReturn = _frozen;
    await cubit.deactivate(password: 'dogru');

    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.errorCode, isNull);
  });
}
