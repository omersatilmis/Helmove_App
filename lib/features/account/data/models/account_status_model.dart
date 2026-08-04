import 'package:equatable/equatable.dart';

/// `GET /api/account/status` yanıtı — hesabın dondurma/silme durumu.
class AccountStatusModel extends Equatable {
  /// Hesap donduruldu mu?
  final bool isDeactivated;

  final DateTime? deactivatedAt;

  /// Silme randevusu var mı?
  final bool isDeletionScheduled;

  final DateTime? deletionRequestedAt;

  /// Verilerin kalıcı silineceği an.
  final DateTime? deletionScheduledAt;

  /// Silmeye kalan gün. Sunucu hesaplar — iki taraf farklı saat diliminde
  /// olduğunda istemcinin tarih çıkarması yapması yanlış sonuç veriyordu.
  final int? daysUntilDeletion;

  /// Toplam geri dönüş süresi (gün).
  final int gracePeriodDays;

  /// Süren bir abonelik var mı? Varsa silmeden önce mağazadan iptal uyarısı
  /// gösterilir — App Store/Play aboneliği sunucudan iptal edilemez.
  final bool hasActiveSubscription;

  final DateTime? subscriptionEndsAt;
  final String? activeProductId;

  /// Hesabın şifresi var mı? Yoksa (Google/Apple girişi) onay ekranında
  /// şifre alanı gösterilmez.
  final bool hasPassword;

  const AccountStatusModel({
    required this.isDeactivated,
    required this.isDeletionScheduled,
    required this.gracePeriodDays,
    required this.hasActiveSubscription,
    required this.hasPassword,
    this.deactivatedAt,
    this.deletionRequestedAt,
    this.deletionScheduledAt,
    this.daysUntilDeletion,
    this.subscriptionEndsAt,
    this.activeProductId,
  });

  /// Hesap tamamen normal mi?
  bool get isHealthy => !isDeactivated && !isDeletionScheduled;

  static AccountStatusModel? tryParse(Map<String, dynamic> json) {
    bool toBool(String key) => json[key] == true;

    DateTime? toDate(String key) {
      final raw = json[key];
      if (raw == null) return null;
      return DateTime.tryParse(raw.toString())?.toLocal();
    }

    int? toInt(String key) {
      final raw = json[key];
      if (raw == null) return null;
      if (raw is int) return raw;
      return int.tryParse(raw.toString());
    }

    return AccountStatusModel(
      isDeactivated: toBool('isDeactivated'),
      deactivatedAt: toDate('deactivatedAt'),
      isDeletionScheduled: toBool('isDeletionScheduled'),
      deletionRequestedAt: toDate('deletionRequestedAt'),
      deletionScheduledAt: toDate('deletionScheduledAt'),
      daysUntilDeletion: toInt('daysUntilDeletion'),
      gracePeriodDays: toInt('gracePeriodDays') ?? 30,
      hasActiveSubscription: toBool('hasActiveSubscription'),
      subscriptionEndsAt: toDate('subscriptionEndsAt'),
      activeProductId: json['activeProductId']?.toString(),
      hasPassword: toBool('hasPassword'),
    );
  }

  @override
  List<Object?> get props => [
    isDeactivated,
    deactivatedAt,
    isDeletionScheduled,
    deletionRequestedAt,
    deletionScheduledAt,
    daysUntilDeletion,
    gracePeriodDays,
    hasActiveSubscription,
    subscriptionEndsAt,
    activeProductId,
    hasPassword,
  ];
}

/// Silme gerekçeleri — backend'deki `AccountDeletionReason` enum'unun adları.
///
/// Sunucuya <b>ad</b> olarak gönderilir (sıra numarası değil): listeye yeni
/// sebep eklenip aradan biri çıkarılsa bile eski kayıtlar anlamını korur.
enum AccountDeletionReason {
  notSpecified('NotSpecified'),
  noLongerUsing('NoLongerUsing'),
  usingAnotherApp('UsingAnotherApp'),
  missingFeatures('MissingFeatures'),
  technicalIssues('TechnicalIssues'),
  tooManyNotifications('TooManyNotifications'),
  privacyConcerns('PrivacyConcerns'),
  tooExpensive('TooExpensive'),
  harassmentOrSafety('HarassmentOrSafety'),
  other('Other');

  final String wireName;

  const AccountDeletionReason(this.wireName);

  /// Kullanıcıya sunulan seçenekler — "belirtilmedi" listede yer almaz.
  static List<AccountDeletionReason> get selectable => values
      .where((r) => r != AccountDeletionReason.notSpecified)
      .toList(growable: false);
}
