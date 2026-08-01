import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/constants/subscription_products.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/enums/app_feature.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/services/subscription_service.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/theme/tier_palette.dart';
import 'package:helmove/core/utils/tier_benefits.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Kilitli bir özelliğe dokunulduğunda açılan yükseltme sheet'i.
///
/// Kullanıcıya üç şeyi bir arada gösterir: neden engellendiğini (tetikleyen
/// özellik), seviyenin tamamında ne olduğunu ([benefitsFor]) ve fiyatı.
/// Satın alma burada yapılmaz — CTA `/plan` sayfasına götürür, böylece satın
/// alma/restore mantığı tek yerde kalır.
class TierUpsellSheet extends StatefulWidget {
  final UserTier requiredTier;
  final String featureTitle;
  final String featureDescription;
  final IconData icon;

  /// Verilirse fayda listesinde bu özelliğin satırı vurgulanır.
  final AppFeature? feature;

  const TierUpsellSheet({
    super.key,
    required this.requiredTier,
    required this.featureTitle,
    required this.featureDescription,
    this.icon = Icons.lock_outline,
    this.feature,
  });

  static Future<void> show(
    BuildContext context, {
    required UserTier requiredTier,
    required String featureTitle,
    required String featureDescription,
    IconData icon = Icons.lock_outline,
    AppFeature? feature,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // Kabuğun iç navigator'ında açılırsa alt menü sheet'in üstünde kalır
      // (bkz. ReportBottomSheet'teki aynı hata) — kök navigator zorunlu.
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TierUpsellSheet(
        requiredTier: requiredTier,
        featureTitle: featureTitle,
        featureDescription: featureDescription,
        icon: icon,
        feature: feature,
      ),
    );
  }

  @override
  State<TierUpsellSheet> createState() => _TierUpsellSheetState();
}

class _TierUpsellSheetState extends State<TierUpsellSheet> {
  /// Mağazadan gelen "şundan başlayan" fiyat metni. Null kalırsa fiyat satırı
  /// hiç çizilmez — offerings çağrısı CTA'yı asla bloke etmez.
  String? _priceLabel;

  @override
  void initState() {
    super.initState();
    _loadPrice();
  }

  Future<void> _loadPrice() async {
    try {
      final offerings = await sl<SubscriptionService>().getOfferings();
      if (!mounted) return;
      final label = _cheapestPriceLabel(offerings);
      if (label != null) setState(() => _priceLabel = label);
    } catch (_) {
      // Fiyat kozmetik: RevenueCat yapılandırılmamış/çevrimdışı olabilir.
    }
  }

  /// Öncelik aylık üründe: kullanıcı "aydan kaça" sorusunun cevabını arar.
  /// Aylık ürün yoksa mevcut en ucuz pakete kendi periyot etiketiyle düşülür.
  String? _cheapestPriceLabel(Offerings offerings) {
    final l10n = AppLocalizations.of(context)!;
    const wantedIds = SubscriptionProducts.plusProductIds;

    final packages = <String, StoreProduct>{};
    for (final offering in [
      if (offerings.current != null) offerings.current!,
      ...offerings.all.values,
    ]) {
      for (final package in offering.availablePackages) {
        final product = package.storeProduct;
        if (wantedIds.contains(product.identifier)) {
          packages.putIfAbsent(product.identifier, () => product);
        }
      }
    }
    if (packages.isEmpty) return null;

    // plusProductIds listesinin ilk elemanı aylık üründür.
    final monthlyId = wantedIds.first;
    final monthly = packages[monthlyId];
    if (monthly != null) {
      return '${monthly.priceString}${l10n.perMonth}';
    }

    final cheapest = packages.values.reduce(
      (a, b) => a.price <= b.price ? a : b,
    );
    final period = SubscriptionProducts.periodLabelForProductId(
      cheapest.identifier,
      l10n,
    );
    return '${cheapest.priceString}$period';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final palette = TierPalette.of(widget.requiredTier);
    final accent = palette.textAccent(context);
    final benefits = benefitsFor(widget.requiredTier, l10n);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Sürükleme tutamağı
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                _Halo(palette: palette, icon: widget.icon),
                const SizedBox(height: 16),
                Text(
                  '✦  HELMOVE ${palette.label.toUpperCase()}  ✦',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.featureTitle,
                  // AppTextStyles.h2 light-tema rengini sabit taşır; renk her
                  // zaman temadan gelmeli (dark modda okunmama hatasının kaynağı).
                  style: AppTextStyles.h2.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  widget.featureDescription,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),
                Divider(color: theme.colorScheme.outlineVariant, height: 1),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.upsellIncludedTitle(palette.label),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...benefits.map(
                  (benefit) => _BenefitRow(
                    benefit: benefit,
                    accent: accent,
                    isHighlighted:
                        widget.feature != null &&
                        benefit.feature == widget.feature,
                  ),
                ),
                const SizedBox(height: 22),
                _UpgradeButton(
                  palette: palette,
                  label: l10n.upgradeToTier(palette.label),
                  priceLabel: _priceLabel == null
                      ? null
                      : l10n.upsellPriceFrom(_priceLabel!),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/plan');
                  },
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    l10n.notNow,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  final TierPalette palette;
  final IconData icon;

  const _Halo({required this.palette, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: palette.linearGradient(),
        boxShadow: [
          BoxShadow(
            color: palette.gradientStart.withValues(alpha: 0.35),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 34),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final TierBenefit benefit;
  final Color accent;
  final bool isHighlighted;

  const _BenefitRow({
    required this.benefit,
    required this.accent,
    required this.isHighlighted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isHighlighted ? 0.22 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 15, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              benefit.label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w400,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeButton extends StatelessWidget {
  final TierPalette palette;
  final String label;
  final String? priceLabel;
  final VoidCallback onTap;

  const _UpgradeButton({
    required this.palette,
    required this.label,
    required this.priceLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: palette.linearGradient(),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTextStyles.button.copyWith(color: Colors.white),
                ),
                if (priceLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    priceLabel!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
