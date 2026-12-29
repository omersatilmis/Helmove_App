import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/tier_limits.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/core/widgets/tier_upsell_sheet.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/features/profile/domain/entities/motorcycle_entity.dart';
import 'package:helmove/features/profile/presentation/providers/profile_provider.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/about/bike_card_widget.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class MyGaragePage extends StatefulWidget {
  const MyGaragePage({super.key});

  @override
  State<MyGaragePage> createState() => _MyGaragePageState();
}

class _MyGaragePageState extends State<MyGaragePage> {
  bool _isAddingNew = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileProvider>().loadMotorcycles();
    });
  }

  void _addNewBike() {
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context)!;
    final tier = context.read<AuthProvider>().currentUser?.tier ?? UserTier.free;
    final count = context.read<ProfileProvider>().motorcycles.length;

    if (!TierLimits.canAddMotorcycle(tier, count)) {
      final limit = TierLimits.motorcycleLimit(tier);

      if (tier.isPlus) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.bikeLimitReachedPlus(limit)),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
        return;
      }

      TierUpsellSheet.show(
        context,
        requiredTier: UserTier.plus,
        featureTitle: l10n.motorcycleLimitReachedTitle,
        featureDescription:
            '${l10n.bikeLimitReached(limit)} '
            '${l10n.bikeLimitUpgradeHint('Plus')}',
        icon: Icons.two_wheeler_rounded,
      );
      return;
    }

    setState(() {
      _isAddingNew = true;
    });
  }

  void _cancelAddNew() {
    setState(() {
      _isAddingNew = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return const SizedBox.shrink();

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leadingWidth: 64,
          leading: Center(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: AppFrostedButton(
                icon: Icons.arrow_back_ios_new_rounded,
                size: 40,
                iconSize: 20,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ),
          title: Text(
            l10n.myGarage,
            style: AppTextStyles.h3.copyWith(
              color: primaryText,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          centerTitle: true,
        ),
        body: Consumer<ProfileProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && provider.motorcycles.isEmpty) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }

            final bikes = provider.motorcycles;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                10,
                20,
                MediaQuery.paddingOf(context).bottom + 36,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bikes.isNotEmpty || _isAddingNew)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 10),
                      child: Text(
                        l10n.myGarage.toUpperCase(),
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: secondaryText,
                        ),
                      ),
                    ),

                  if (bikes.isEmpty && !_isAddingNew)
                    _EmptyGarageCard(
                      isDark: isDark,
                      message: l10n.noBikesYet,
                      buttonLabel: l10n.addBike,
                      onAddTap: _addNewBike,
                    ),

                  ...bikes.map((bike) {
                    return BikeCardWidget(
                      key: ValueKey(bike.id ?? bike.hashCode),
                      bike: bike,
                    );
                  }),

                  if (_isAddingNew)
                    BikeCardWidget(
                      key: const ValueKey("new_bike_garage"),
                      bike: const MotorcycleEntity(brand: "", model: ""),
                      initialEdit: true,
                      onDelete: _cancelAddNew,
                      onSave: _cancelAddNew,
                    ),

                  if (bikes.isNotEmpty && !_isAddingNew) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton.icon(
                        onPressed: _addNewBike,
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: Text(
                          l10n.addBike,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: softFill,
                          foregroundColor: softText,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: StadiumBorder(
                            side: BorderSide(color: softBorder, width: 1),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EmptyGarageCard extends StatelessWidget {
  final bool isDark;
  final String message;
  final String buttonLabel;
  final VoidCallback onAddTap;

  const _EmptyGarageCard({
    required this.isDark,
    required this.message,
    required this.buttonLabel,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final dashColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.14);
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: CustomPaint(
        painter: _DashedRoundedRectPainter(
          color: dashColor,
          radius: 22,
          strokeWidth: 1.1,
          dashLength: 5,
          gapLength: 4,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          decoration: BoxDecoration(
            color: cardBg.withValues(alpha: isDark ? 0.65 : 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.two_wheeler_outlined,
                size: 46,
                color: secondaryText.withValues(alpha: 0.72),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 14.5,
                  color: secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              TextButton.icon(
                onPressed: onAddTap,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: softFill,
                  foregroundColor: softText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 11,
                  ),
                  shape: StadiumBorder(
                    side: BorderSide(color: softBorder, width: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dashLength,
    required this.gapLength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.dashLength != dashLength ||
      old.gapLength != gapLength;
}
