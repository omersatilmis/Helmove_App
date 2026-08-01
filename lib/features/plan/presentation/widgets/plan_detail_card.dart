import 'package:flutter/material.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/theme/tier_palette.dart';
import 'package:helmove/features/plan/presentation/widgets/plan_model.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Seçili tier + süre kombinasyonunun tek kartı.
///
/// Eski `PremiumPlanCard` yedi kartlık carousel için tasarlanmıştı; burada
/// kart tekil olduğundan fiyat ve fayda listesi ekranın tamamını kullanır.
class PlanDetailCard extends StatelessWidget {
  final PlanModel plan;

  /// Kullanıcı bu planı (veya üstünü) zaten aldıysa satın alma yerine
  /// "Mevcut Planınız" rozeti gösterilir.
  final bool isActive;

  final bool isPurchasing;
  final VoidCallback onBuyTap;

  const PlanDetailCard({
    super.key,
    required this.plan,
    required this.isActive,
    required this.isPurchasing,
    required this.onBuyTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final palette = TierPalette.of(plan.tier);
    final accent = palette.textAccent(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: palette.gradientStart.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fiyat ve rozet aynı satırda: rozet kendi genişliğini alır, KALAN
          // alanın tamamı fiyata gider. (Eskiden fiyat Flexible, yanında da
          // Spacer vardı; ikisi de flex:1 olduğu için boş alanı yarı yarıya
          // paylaşıyor ve fiyat "₺49…" diye kesiliyordu.)
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        plan.price,
                        maxLines: 1,
                        style: AppTextStyles.h1.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontSize: 34,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        plan.period,
                        maxLines: 1,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (plan.savingsPercent != null && plan.savingsPercent! > 0) ...[
                const SizedBox(width: 8),
                _SavingsBadge(
                  text: l10n.planSavePercent(plan.savingsPercent!),
                  palette: palette,
                ),
              ] else if (plan.badge != null &&
                  plan.badge!.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                _SavingsBadge(text: plan.badge!, palette: palette),
              ],
            ],
          ),
          if (plan.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              plan.description,
              style: AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Divider(color: theme.colorScheme.outlineVariant, height: 1),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final feature in plan.features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              feature,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: theme.colorScheme.onSurface,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: isActive
                ? _ActivePlanBadge(palette: palette)
                : _BuyButton(
                    palette: palette,
                    isPurchasing: isPurchasing,
                    onTap: onBuyTap,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SavingsBadge extends StatelessWidget {
  final String text;
  final TierPalette palette;

  const _SavingsBadge({required this.text, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: palette.linearGradient(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodySmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _ActivePlanBadge extends StatelessWidget {
  final TierPalette palette;

  const _ActivePlanBadge({required this.palette});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = palette.textAccent(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_rounded, color: accent, size: 20),
          const SizedBox(width: 8),
          Text(
            AppLocalizations.of(context)!.yourCurrentPlan,
            style: AppTextStyles.button.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _BuyButton extends StatelessWidget {
  final TierPalette palette;
  final bool isPurchasing;
  final VoidCallback onTap;

  const _BuyButton({
    required this.palette,
    required this.isPurchasing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isPurchasing ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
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
          child: isPurchasing
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              : Text(
                  AppLocalizations.of(context)!.startNowUpper,
                  style: AppTextStyles.button.copyWith(color: Colors.white),
                ),
        ),
      ),
    );
  }
}
