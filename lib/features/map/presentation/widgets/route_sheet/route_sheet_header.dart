import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/format_utils.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../domain/entities/route_entity.dart';

/// Rota alt panelinin üst bölümü: trafik kapsülü, aksiyon ikonları ve hero
/// süre / mesafe / tahmini varış satırı.
class RouteSheetHeader extends StatelessWidget {
  final RouteEntity route;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final VoidCallback onShare;
  final VoidCallback onClose;

  const RouteSheetHeader({
    super.key,
    required this.route,
    required this.isSaved,
    required this.onToggleSave,
    required this.onShare,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final trafficLabel = _trafficLabel(route, l10n);
    final trafficColor = _getTrafficColor(route, colorScheme);

    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final pillBg = isDark
        ? AppColors.darkSurfaceContainer
        : const Color(0xFFF2F2F5);
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    Widget metaPill(IconData icon, String text) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: pillBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: hairline, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: secondaryText),
            const SizedBox(width: 5),
            Text(
              text,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: primaryText.withValues(alpha: 0.88),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: trafficColor.withValues(alpha: isDark ? 0.16 : 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: trafficColor.withValues(alpha: 0.38),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: trafficColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    trafficLabel,
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: trafficColor,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (AppFeatureFlags.showSaveRouteButton) ...[
              _RouteActionIcon(
                icon: isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                tooltip: l10n.save,
                onTap: onToggleSave,
              ),
              const SizedBox(width: 8),
            ],
            _RouteActionIcon(
              icon: Icons.share_outlined,
              tooltip: l10n.share,
              onTap: onShare,
            ),
            const SizedBox(width: 8),
            _RouteActionIcon(
              icon: Icons.close_rounded,
              tooltip: l10n.cancel,
              onTap: () {
                HapticFeedback.selectionClick();
                onClose();
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text(
              FormatUtils.formatDuration(route.durationSeconds),
              style: AppTextStyles.h1.copyWith(
                color: primaryText,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                height: 1.05,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            metaPill(
              Icons.add_road_rounded,
              FormatUtils.formatDistance(route.distanceMeters),
            ),
            metaPill(
              Icons.schedule_rounded,
              '${l10n.map_eta_label} ${FormatUtils.formatEta(route.durationSeconds)}',
            ),
          ],
        ),
      ],
    );
  }

  Color _getTrafficColor(RouteEntity route, ColorScheme colorScheme) {
    final level = _worstCongestionScore(route.congestion);
    if (level == 4) return colorScheme.error;
    if (level == 3) return Colors.orange.shade700;
    if (level == 2) return Colors.orange.shade400;
    return Colors.green.shade600;
  }

  String _trafficLabel(RouteEntity route, AppLocalizations l10n) {
    final level = _worstCongestionScore(route.congestion);
    switch (level) {
      case 4:
        return l10n.map_traffic_severe;
      case 3:
        return l10n.map_traffic_heavy;
      case 2:
        return l10n.map_traffic_moderate;
      case 1:
        return l10n.map_traffic_low;
      default:
        return l10n.map_traffic_clear;
    }
  }

  int _worstCongestionScore(List<String>? congestion) {
    if (congestion == null || congestion.isEmpty) return 0;
    var worstScore = 0;
    for (final item in congestion) {
      final score = _congestionScore(item);
      if (score > worstScore) worstScore = score;
    }
    return worstScore;
  }

  int _congestionScore(String value) {
    switch (value.trim().toLowerCase()) {
      case 'severe':
        return 4;
      case 'heavy':
        return 3;
      case 'moderate':
        return 2;
      case 'low':
        return 1;
      default:
        return 0;
    }
  }
}

class _RouteActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RouteActionIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -2),
      child: Tooltip(
        message: tooltip,
        child: AppFrostedButton(
          icon: icon,
          onTap: onTap,
          size: 34,
          iconSize: 18,
        ),
      ),
    );
  }
}
