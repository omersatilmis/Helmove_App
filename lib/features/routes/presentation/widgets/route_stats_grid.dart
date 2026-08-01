import 'package:flutter/material.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Rota istatistik grid'i — renkli ikon rozetli modern kartlar.
/// Her kart: yumuşak zeminli dairesel ikon + büyük değer (küçük birim) + etiket,
/// vurgu renginde ince gradient/kenarlık.
class RouteStatsGrid extends StatelessWidget {
  final SharedRouteEntity route;
  const RouteStatsGrid({super.key, required this.route});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.55,
      children: [
        _StatCard(
          icon: Icons.straighten_rounded,
          label: l10n.distance,
          value: route.distanceFormatted,
          color: const Color(0xFF4FC3F7),
        ),
        _StatCard(
          icon: Icons.timer_outlined,
          label: l10n.statDuration,
          value: route.durationFormatted,
          color: const Color(0xFF9575CD),
        ),
        if (route.avgSpeedKmh != null)
          _StatCard(
            icon: Icons.speed_rounded,
            label: l10n.statAvgSpeed,
            value: route.avgSpeedKmh!.toStringAsFixed(0),
            unit: l10n.speedUnitKmh,
            color: const Color(0xFF66BB6A),
          ),
        if (route.maxSpeedKmh != null)
          _StatCard(
            icon: Icons.bolt_rounded,
            label: l10n.statMaxSpeed,
            value: route.maxSpeedKmh!.toStringAsFixed(0),
            unit: l10n.speedUnitKmh,
            color: AppColors.primary,
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? unit;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              color.withValues(alpha: 0.10),
              scheme.surfaceContainerLow,
            ),
            scheme.surfaceContainerLow,
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  text: value,
                  style: AppTextStyles.h3.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                  children: [
                    if (unit != null && unit!.isNotEmpty)
                      TextSpan(
                        text: ' $unit',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
