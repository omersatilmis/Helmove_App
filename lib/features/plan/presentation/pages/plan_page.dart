import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/constants/subscription_products.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/services/subscription_service.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/theme/tier_palette.dart';
import 'package:helmove/core/utils/tier_benefits.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/features/plan/domain/entities/subscription_plan_entity.dart';
import 'package:helmove/features/plan/presentation/widgets/plan_detail_card.dart';
import 'package:helmove/features/plan/presentation/widgets/plan_model.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../bloc/subscription_bloc.dart';
import '../bloc/subscription_event.dart';
import '../bloc/subscription_state.dart';

class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<SubscriptionBloc>()
        ..add(const LoadOfferingsEvent())
        ..add(const GetSubscriptionPlansEvent())
        ..add(const CheckPremiumStatusEvent()),
      child: const _PlanView(),
    );
  }
}

/// Plan seçimi: üstte tier (Plus/Pro), altında süre (Aylık/6 Ay/Yıllık),
/// altında da seçilen kombinasyonun tek kartı.
///
/// Önceki sürüm yedi planı yatay carousel'de gösteriyor, kullanıcı iki tier'ı
/// karşılaştırmak için sayfalar arasında geziniyordu.
class _PlanView extends StatefulWidget {
  const _PlanView();

  @override
  State<_PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<_PlanView> {
  /// Plus tek ücretli seviyedir — Pro kaldırıldı, tier seçimi yok.
  static const UserTier _tier = UserTier.plus;

  /// Varsayılan yıllık: en iyi birim fiyat önde dursun.
  PlanPeriod _selectedPeriod = PlanPeriod.yearly;

  // ── Offerings → ürün eşlemesi ─────────────────────────────────────────────

  Map<String, Package> _packagesById(Offerings? offerings) {
    if (offerings == null) return const {};

    final byId = <String, Package>{};
    for (final offering in [
      if (offerings.current != null) offerings.current!,
      ...offerings.all.values,
    ]) {
      for (final package in offering.availablePackages) {
        final rawId = package.storeProduct.identifier;
        final normalizedId = SubscriptionProducts.normalizeProductId(rawId);
        if (SubscriptionProducts.isKnownProductId(normalizedId)) {
          byId.putIfAbsent(normalizedId, () => package);
        }
      }
    }
    return byId;
  }

  Map<String, SubscriptionPlanEntity> _backendPlansByCode(
    List<SubscriptionPlanEntity> plans,
  ) {
    return {
      for (final plan in plans)
        if (plan.code.trim().isNotEmpty) plan.code: plan,
    };
  }

  String _periodLabel(
    StoreProduct product,
    String productId,
    AppLocalizations l10n,
  ) {
    return switch (product.subscriptionPeriod) {
      'P1M' => l10n.perMonth,
      'P6M' => l10n.perSixMonths,
      'P1Y' => l10n.perYear,
      _ => SubscriptionProducts.periodLabelForProductId(productId, l10n),
    };
  }

  List<PlanPeriod> _availablePeriods(UserTier tier, Map<String, Package> byId) {
    return PlanPeriod.values.where((period) {
      final productId = SubscriptionProducts.productIdFor(tier, period);
      return productId != null && byId.containsKey(productId);
    }).toList();
  }

  /// Aylık plana kıyasla birim fiyat tasarrufu. Aylık ürün mağazada yoksa
  /// kıyas noktası olmadığından rozet gösterilmez.
  int? _savingsPercent(
    UserTier tier,
    PlanPeriod period,
    Map<String, Package> byId,
  ) {
    if (period == PlanPeriod.monthly) return null;

    final monthlyId = SubscriptionProducts.productIdFor(
      tier,
      PlanPeriod.monthly,
    );
    final currentId = SubscriptionProducts.productIdFor(tier, period);
    final monthly = monthlyId == null ? null : byId[monthlyId];
    final current = currentId == null ? null : byId[currentId];
    if (monthly == null || current == null) return null;

    final monthlyPrice = monthly.storeProduct.price;
    if (monthlyPrice <= 0) return null;

    final equivalent = current.storeProduct.price / period.months;
    final saving = ((1 - equivalent / monthlyPrice) * 100).round();
    return saving > 0 ? saving : null;
  }

  PlanModel? _planFor(
    UserTier tier,
    PlanPeriod period,
    Map<String, Package> byId,
    Map<String, SubscriptionPlanEntity> backendByCode,
    AppLocalizations l10n,
  ) {
    final productId = SubscriptionProducts.productIdFor(tier, period);
    if (productId == null) return null;
    final package = byId[productId];
    if (package == null) return null;

    final product = package.storeProduct;
    final backendPlan = backendByCode[productId];
    final backendDescription = backendPlan?.fullDescription.isNotEmpty == true
        ? backendPlan!.fullDescription
        : backendPlan?.description ?? '';

    return PlanModel(
      title: SubscriptionProducts.titleForProductId(productId, l10n),
      price: product.priceString,
      period: _periodLabel(product, productId, l10n),
      description: backendDescription,
      productId: productId,
      tier: tier,
      badge: backendPlan?.badge,
      rcPackage: package,
      savingsPercent: _savingsPercent(tier, period, byId),
      // Backend özellik listesi döndürüyorsa o kazanır; aksi halde
      // uygulamanın ortak fayda listesi (tier_benefits.dart) kullanılır.
      features: backendPlan?.features.isNotEmpty == true
          ? backendPlan!.features
          : fallbackFeatureLabels(tier, l10n),
    );
  }

  /// Bloc'un taşıdığı geri bildirim kimliğini aktif dildeki metne çevirir.
  /// Sunucudan gelen ham metinler ([successMessage]/[errorMessage]) olduğu
  /// gibi aktarılır.
  String? _subscriptionFeedbackText(
    SubscriptionState state,
    AppLocalizations l10n,
  ) {
    final detail = state.feedbackDetail ?? '';
    return switch (state.feedback) {
      SubscriptionFeedback.restored => l10n.subscriptionRestoredMessage,
      SubscriptionFeedback.nothingToRestore => l10n.noSubscriptionToRestore,
      SubscriptionFeedback.restoreError => l10n.restoreError(detail),
      SubscriptionFeedback.purchaseCompleted => l10n.subscriptionCompleted,
      SubscriptionFeedback.purchaseError => l10n.purchaseError(detail),
      SubscriptionFeedback.purchaseSyncFailed => l10n.purchaseSyncFailed(detail),
      null => state.successMessage ?? state.errorMessage,
    };
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final scale = (size.width / 375).clamp(0.9, 1.1);
    final horizontalPadding = (size.width * 0.05).clamp(16.0, 24.0);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Arka plan dekorasyonu
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.1),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 100,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppFrostedButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => context.pop(),
                      ),
                      Expanded(
                        child: Text(
                          l10n.select_plan,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.h3.copyWith(
                            fontSize: 22 * scale,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: BlocConsumer<SubscriptionBloc, SubscriptionState>(
                    listenWhen: (previous, current) {
                      return previous.purchaseStatus !=
                              current.purchaseStatus ||
                          previous.feedback != current.feedback ||
                          previous.successMessage != current.successMessage ||
                          previous.errorMessage != current.errorMessage;
                    },
                    listener: (context, state) {
                      final feedback = _subscriptionFeedbackText(state, l10n);
                      if (state.purchaseStatus == PurchaseStatus.success) {
                        if (feedback == null) return;
                        context.read<AuthProvider>().refreshCurrentUser();
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(feedback)));
                      } else if (state.purchaseStatus ==
                          PurchaseStatus.failure) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(feedback ?? l10n.operationFailed),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    builder: (context, state) {
                      final authTier =
                          context.watch<AuthProvider>().currentUser?.tier ??
                          UserTier.free;
                      final activeTier =
                          state.currentTier.tierIndex >= authTier.tierIndex
                          ? state.currentTier
                          : authTier;

                      // Halihazırda ücretli aboneliği olan kullanıcıya plan
                      // seçim ekranı gösterilmez (yalnız abonelik almasını
                      // istediklerimiz görür). Bunun yerine yönetim görünümü.
                      if (activeTier.isPremium) {
                        return _AlreadySubscribedView(tier: activeTier);
                      }

                      return _buildSelection(
                        context,
                        state,
                        activeTier,
                        horizontalPadding,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelection(
    BuildContext context,
    SubscriptionState state,
    UserTier activeTier,
    double horizontalPadding,
  ) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final byId = _packagesById(state.offerings);

    if (byId.isEmpty) {
      return state.status == SubscriptionStatus.loading
          ? const Center(child: CircularProgressIndicator())
          : _LoadError(
              onRetry: () => context.read<SubscriptionBloc>().add(
                const LoadOfferingsEvent(),
              ),
            );
    }

    final periods = _availablePeriods(_tier, byId);
    // Seçili süre bu tier'da satılmıyorsa mevcut ilk süreye düşülür.
    final effectivePeriod = periods.contains(_selectedPeriod)
        ? _selectedPeriod
        : (periods.isEmpty ? _selectedPeriod : periods.first);

    final plan = _planFor(
      _tier,
      effectivePeriod,
      byId,
      _backendPlansByCode(state.plans),
      l10n,
    );
    final palette = TierPalette.of(_tier);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        children: [
          if (activeTier == UserTier.free)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                l10n.planCurrentFree,
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          // Tier seçici kaldırıldı: Plus tek ücretli seviye.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: palette.linearGradient(),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '✦  HELMOVE ${palette.label.toUpperCase()}  ✦',
              style: AppTextStyles.bodySmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Segmented<PlanPeriod>(
            values: PlanPeriod.values,
            selected: effectivePeriod,
            palette: palette,
            labelOf: (period) => period.label(l10n),
            isEnabled: periods.contains,
            onChanged: (period) => setState(() => _selectedPeriod = period),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: plan == null
                ? Center(
                    child: Text(
                      l10n.planLoadError,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : PlanDetailCard(
                    plan: plan,
                    isActive: activeTier.tierIndex >= plan.tierIndex,
                    isPurchasing:
                        state.purchaseStatus == PurchaseStatus.loading,
                    onBuyTap: () {
                      if (state.purchaseStatus == PurchaseStatus.loading) {
                        return;
                      }
                      if (activeTier.tierIndex >= plan.tierIndex) {
                        sl<SubscriptionService>().presentCustomerCenter();
                        return;
                      }
                      final package = plan.rcPackage;
                      if (package == null) return;
                      context.read<SubscriptionBloc>().add(
                        PurchasePackageEvent(package),
                      );
                    },
                  ),
          ),
          if (Platform.isIOS || Platform.isAndroid)
            TextButton(
              onPressed: () => context.read<SubscriptionBloc>().add(
                const RestorePurchasesEvent(),
              ),
              child: Text(
                l10n.restore_purchases,
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Tier ve süre seçicilerinin ortak segment kontrolü.
class _Segmented<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final TierPalette palette;

  /// Mağazada karşılığı olmayan segmentler pasifleştirilir.
  final bool Function(T)? isEnabled;

  /// Segment başına farklı degrade gerektiğinde (tier seçici) kullanılır.
  final TierPalette Function(T)? gradientOf;

  const _Segmented({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    required this.palette,
    this.isEnabled,
    this.gradientOf,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: values.map((value) {
          final isSelected = value == selected;
          final enabled = isEnabled?.call(value) ?? true;
          final itemPalette = gradientOf?.call(value) ?? palette;

          return Expanded(
            child: GestureDetector(
              onTap: enabled ? () => onChanged(value) : null,
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: isSelected ? itemPalette.linearGradient() : null,
                ),
                child: Text(
                  labelOf(value),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.medium.copyWith(
                    fontSize: 14,
                    letterSpacing: 0.4,
                    color: isSelected
                        ? Colors.white
                        : theme.colorScheme.onSurface.withValues(
                            alpha: enabled ? 0.7 : 0.3,
                          ),
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 40,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.planLoadError,
            style: AppTextStyles.bodyMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

/// Zaten ücretli aboneliği olan kullanıcıya gösterilir: plan satışı yerine
/// mevcut aboneliği yönetme görünümü.
class _AlreadySubscribedView extends StatelessWidget {
  final UserTier tier;
  const _AlreadySubscribedView({required this.tier});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final palette = TierPalette.of(tier);
    final accent = palette.textAccent(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: palette.linearGradient(),
                boxShadow: [
                  BoxShadow(
                    color: palette.gradientStart.withValues(alpha: 0.3),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                size: 44,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.alreadySubscribedTo(palette.label),
              textAlign: TextAlign.center,
              style: AppTextStyles.h3.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.alreadySubscribedMessage(palette.label),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    sl<SubscriptionService>().presentCustomerCenter(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  l10n.manageSubscription,
                  style: AppTextStyles.button.copyWith(color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (Platform.isIOS || Platform.isAndroid)
              TextButton(
                onPressed: () => context.read<SubscriptionBloc>().add(
                  const RestorePurchasesEvent(),
                ),
                child: Text(
                  l10n.restore_purchases,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
