import 'package:flutter_test/flutter_test.dart';
import 'package:helmove/features/account/data/models/account_status_model.dart';

void main() {
  group('AccountStatusModel.tryParse', () {
    test('tam yanıtı okur', () {
      final model = AccountStatusModel.tryParse({
        'isDeactivated': true,
        'deactivatedAt': '2026-08-01T10:00:00Z',
        'isDeletionScheduled': true,
        'deletionRequestedAt': '2026-08-01T10:00:00Z',
        'deletionScheduledAt': '2026-08-31T10:00:00Z',
        'daysUntilDeletion': 29,
        'gracePeriodDays': 30,
        'hasActiveSubscription': true,
        'subscriptionEndsAt': '2026-09-15T00:00:00Z',
        'activeProductId': 'plus_yearly_1',
        'hasPassword': true,
      })!;

      expect(model.isDeactivated, isTrue);
      expect(model.isDeletionScheduled, isTrue);
      expect(model.daysUntilDeletion, 29);
      expect(model.gracePeriodDays, 30);
      expect(model.hasActiveSubscription, isTrue);
      expect(model.activeProductId, 'plus_yearly_1');
      expect(model.hasPassword, isTrue);
    });

    test('sağlıklı hesapta tüm bayraklar kapalı', () {
      final model = AccountStatusModel.tryParse({
        'isDeactivated': false,
        'isDeletionScheduled': false,
        'gracePeriodDays': 30,
        'hasActiveSubscription': false,
        'hasPassword': true,
      })!;

      expect(model.isHealthy, isTrue);
      expect(model.deletionScheduledAt, isNull);
      expect(model.daysUntilDeletion, isNull);
    });

    test('yalnızca dondurulmuş hesap sağlıklı sayılmaz', () {
      // Silme randevusu olmasa bile kullanıcı geri yükleme ekranını görmeli.
      final model = AccountStatusModel.tryParse({
        'isDeactivated': true,
        'isDeletionScheduled': false,
        'gracePeriodDays': 30,
        'hasActiveSubscription': false,
        'hasPassword': true,
      })!;

      expect(model.isHealthy, isFalse);
    });

    test('eksik alanlar patlamaz, güvenli varsayılanlara düşer', () {
      final model = AccountStatusModel.tryParse(<String, dynamic>{})!;

      expect(model.isDeactivated, isFalse);
      expect(model.isHealthy, isTrue);
      expect(model.gracePeriodDays, 30);
      expect(model.hasPassword, isFalse);
    });

    test('bozuk tarih null olur, model yine kurulur', () {
      final model = AccountStatusModel.tryParse({
        'isDeactivated': true,
        'isDeletionScheduled': true,
        'deletionScheduledAt': 'yarın falan',
        'gracePeriodDays': 30,
        'hasActiveSubscription': false,
        'hasPassword': true,
      })!;

      expect(model.deletionScheduledAt, isNull);
      expect(model.isDeletionScheduled, isTrue);
    });

    test('tarihler yerel saate çevrilir', () {
      // Geri sayım ve tarih gösterimi kullanıcının saat diliminde olmalı.
      final model = AccountStatusModel.tryParse({
        'isDeactivated': true,
        'isDeletionScheduled': true,
        'deletionScheduledAt': '2026-08-31T10:00:00Z',
        'gracePeriodDays': 30,
        'hasActiveSubscription': false,
        'hasPassword': true,
      })!;

      expect(model.deletionScheduledAt!.isUtc, isFalse);
    });

    test('daysUntilDeletion string gelirse de okunur', () {
      final model = AccountStatusModel.tryParse({
        'isDeactivated': true,
        'isDeletionScheduled': true,
        'daysUntilDeletion': '12',
        'gracePeriodDays': 30,
        'hasActiveSubscription': false,
        'hasPassword': true,
      })!;

      expect(model.daysUntilDeletion, 12);
    });
  });

  group('AccountDeletionReason', () {
    test('kablo adları backend enum adlarıyla birebir aynı', () {
      // Sunucu adı çözemezse gerekçe sessizce "NotSpecified" olurdu.
      expect(AccountDeletionReason.noLongerUsing.wireName, 'NoLongerUsing');
      expect(AccountDeletionReason.usingAnotherApp.wireName, 'UsingAnotherApp');
      expect(AccountDeletionReason.missingFeatures.wireName, 'MissingFeatures');
      expect(AccountDeletionReason.technicalIssues.wireName, 'TechnicalIssues');
      expect(
        AccountDeletionReason.tooManyNotifications.wireName,
        'TooManyNotifications',
      );
      expect(AccountDeletionReason.privacyConcerns.wireName, 'PrivacyConcerns');
      expect(AccountDeletionReason.tooExpensive.wireName, 'TooExpensive');
      expect(
        AccountDeletionReason.harassmentOrSafety.wireName,
        'HarassmentOrSafety',
      );
      expect(AccountDeletionReason.other.wireName, 'Other');
    });

    test('"belirtilmedi" kullanıcıya seçenek olarak sunulmaz', () {
      expect(
        AccountDeletionReason.selectable,
        isNot(contains(AccountDeletionReason.notSpecified)),
      );
      expect(AccountDeletionReason.selectable.length, 9);
    });
  });
}
