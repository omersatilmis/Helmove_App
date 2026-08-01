import 'package:helmove/core/enums/user_tier.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PlanModel {
  final String title;

  /// Mağazadan gelen biçimlenmiş fiyat (örn. "₺49,99").
  final String price;

  /// Periyot etiketi (örn. "/ay").
  final String period;

  final String description;
  final List<String> features;
  final String productId;

  /// Renkler [TierPalette.of] ile bu alandan türetilir.
  final UserTier tier;

  /// Backend'den gelen vurgu etiketi (örn. "En Popüler").
  final String? badge;

  /// RevenueCat'ten yüklendiyse dolu; ücretsiz planda null.
  final Package? rcPackage;

  /// Aylık plana kıyasla tasarruf yüzdesi. Aylık plan yoksa ya da planın
  /// kendisi aylıksa null.
  final int? savingsPercent;

  PlanModel({
    required this.title,
    required this.price,
    required this.period,
    this.description = '',
    required this.features,
    required this.productId,
    required this.tier,
    this.badge,
    this.rcPackage,
    this.savingsPercent,
  });

  int get tierIndex => tier.tierIndex;
}
