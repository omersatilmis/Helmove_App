import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Plan sayfasındaki süre seçimi. Her tier'ın üç ürününe karşılık gelir.
enum PlanPeriod {
  monthly(1),
  sixMonths(6),
  yearly(12);

  /// Aylık eşdeğer fiyatı hesaplamak için ay sayısı.
  final int months;
  const PlanPeriod(this.months);

  String label(AppLocalizations l10n) => switch (this) {
    PlanPeriod.monthly => l10n.planPeriodMonthly,
    PlanPeriod.sixMonths => l10n.planPeriodSixMonths,
    PlanPeriod.yearly => l10n.planPeriodYearly,
  };
}

class SubscriptionProducts {
  static const String plusMonthly1 = 'plus_monthly_1';
  static const String plusMonthly6 = 'plus_monthly_6';
  static const String plusYearly1 = 'plus_yearly_1';

  static const List<String> plusProductIds = [
    plusMonthly1,
    plusMonthly6,
    plusYearly1,
  ];

  /// Plus tek ücretli seviyedir — Pro ürünleri RevenueCat ve App Store'dan
  /// kaldırıldı.
  static const List<String> paidProductIds = plusProductIds;

  static const List<String> displayOrder = plusProductIds;

  /// Android Google Play Billing v5+ / RevenueCat ürün kimliğini
  /// `plus_monthly_1:plusm1` şeklinde döndürür; karşılaştırma öncesi
  /// `:basePlanId` sonekini atar.
  static String normalizeProductId(String productId) {
    final trimmed = productId.trim();
    final colonIndex = trimmed.indexOf(':');
    return colonIndex > 0 ? trimmed.substring(0, colonIndex) : trimmed;
  }

  static bool isKnownProductId(String productId) {
    return paidProductIds.contains(normalizeProductId(productId));
  }

  /// Tier + süre → ürün kimliği. Ücretsiz planın ürünü yoktur.
  static String? productIdFor(UserTier tier, PlanPeriod period) {
    return switch ((tier, period)) {
      (UserTier.plus, PlanPeriod.monthly) => plusMonthly1,
      (UserTier.plus, PlanPeriod.sixMonths) => plusMonthly6,
      (UserTier.plus, PlanPeriod.yearly) => plusYearly1,
      (UserTier.free, _) => null,
    };
  }

  static PlanPeriod? periodForProductId(String productId) {
    return switch (normalizeProductId(productId)) {
      plusMonthly1 => PlanPeriod.monthly,
      plusMonthly6 => PlanPeriod.sixMonths,
      plusYearly1 => PlanPeriod.yearly,
      _ => null,
    };
  }

  static UserTier tierForProductId(String productId) {
    if (plusProductIds.contains(normalizeProductId(productId))) {
      return UserTier.plus;
    }
    return UserTier.free;
  }

  /// Ürün adı — aktif dile göre. Store'dan ad gelmediğinde kullanılır.
  static String titleForProductId(String productId, AppLocalizations l10n) {
    return switch (normalizeProductId(productId)) {
      plusMonthly1 => l10n.planPlusMonthly,
      plusMonthly6 => l10n.planPlusSixMonths,
      plusYearly1 => l10n.planPlusYearly,
      _ => productId,
    };
  }

  static String periodLabelForProductId(
    String productId,
    AppLocalizations l10n,
  ) {
    return switch (normalizeProductId(productId)) {
      plusMonthly1 => l10n.perMonth,
      plusMonthly6 => l10n.perSixMonths,
      plusYearly1 => l10n.perYear,
      _ => '',
    };
  }

  static int sortIndex(String productId) {
    final index = displayOrder.indexOf(normalizeProductId(productId));
    return index == -1 ? displayOrder.length : index;
  }

  static List<String> entitlementsForProducts(Iterable<String> productIds) {
    final ids = productIds.map(normalizeProductId).toSet();
    return ids.any(plusProductIds.contains) ? const ['plus'] : const [];
  }
}
