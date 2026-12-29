import 'package:flutter/material.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Rota istatistik grid'i — Apple / Swiss hairline kart tasarımı.
class RouteStatsGrid extends StatelessWidget {
  final SharedRouteEntity route;
  const RouteStatsGrid({super.key, required this.route});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final distanceLabel = '${route.distanceKm.toStringAsFixed(1)} km';
    final h = route.duration.inHours;
    final m = route.duration.inMinutes.remainder(60);
    final durationLabel = h > 0 ? '${h}s $m dk' : '$m dk';

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.65,
      children: [
        _StatCard(
          isDark: isDark,
          icon: Icons.add_road_rounded,
          label: l10n.distance,
          value: distanceLabel,
        ),
        _StatCard(
          isDark: isDark,
          icon: Icons.timer_outlined,
          label: l10n.statDuration,
          value: durationLabel,
        ),
        if (route.avgSpeedKmh != null)
          _StatCard(
            isDark: isDark,
            icon: Icons.speed_rounded,
            label: l10n.statAvgSpeed,
            value: route.avgSpeedKmh!.toStringAsFixed(0),
            unit: l10n.speedUnitKmh,
          ),
        if (route.maxSpeedKmh != null)
          _StatCard(
            isDark: isDark,
            icon: Icons.bolt_rounded,
            label: l10n.statMaxSpeed,
            value: route.maxSpeedKmh!.toStringAsFixed(0),
            unit: l10n.speedUnitKmh,
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String label;
  final String value;
  final String? unit;

  const _StatCard({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: softText, size: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  text: value,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 19,
                    color: primaryText,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                  children: [
                    if (unit != null && unit!.isNotEmpty)
                      TextSpan(
                        text: ' $unit',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: secondaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                label.toUpperCase(),
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.45,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
