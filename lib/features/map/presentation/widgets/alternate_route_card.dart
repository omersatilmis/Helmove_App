import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/format_utils.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../domain/entities/route_entity.dart';

class AlternateRouteCards extends StatelessWidget {
  final List<RouteEntity> routes;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  final String? title;

  const AlternateRouteCards({
    super.key,
    required this.routes,
    required this.selectedIndex,
    this.onSelected,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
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
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    if (routes.isEmpty) {
      return const SizedBox.shrink();
    }

    final minDurationSec = routes
        .map((r) => r.durationSeconds)
        .reduce((a, b) => a < b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              (title ?? l10n.map_alternative_routes_title).toUpperCase(),
              style: AppTextStyles.bodySmall.copyWith(
                color: secondaryText,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: softFill,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: softBorder, width: 1),
              ),
              child: Text(
                l10n.map_route_count(routes.length),
                style: AppTextStyles.bodySmall.copyWith(
                  color: softText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 114,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: routes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final route = routes[index];
              final isSelected = index == selectedIndex;
              final isFree = route.category == RouteCategory.free;
              final badgeText = isFree
                  ? l10n.routeBadgeTollFree
                  : l10n.routeBadgeFastest;
              final badgeIcon = isFree
                  ? Icons.money_off_rounded
                  : Icons.bolt_rounded;
              final badgeColor = isFree
                  ? const Color(0xFF34C759)
                  : softText;
              final diffMin =
                  ((route.durationSeconds - minDurationSec) / 60).round();
              final diffLabel = diffMin <= 0
                  ? (Localizations.localeOf(context).languageCode == 'tr'
                        ? 'En hızlı'
                        : 'Fastest')
                  : '+$diffMin dk';

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onSelected == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onSelected!(index);
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    width: 164,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: isSelected ? softFill : cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? softBorder : hairline,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(badgeIcon, size: 15, color: badgeColor),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                badgeText,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: badgeColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (route.hasToll)
                              const Padding(
                                padding: EdgeInsets.only(right: 2),
                                child: Icon(
                                  Icons.attach_money_rounded,
                                  size: 15,
                                  color: Color(0xFFFFC145),
                                ),
                              ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                size: 17,
                                color: softText,
                              ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              FormatUtils.formatDuration(route.durationSeconds),
                              style: AppTextStyles.h2.copyWith(
                                color: isSelected ? primaryText : secondaryText,
                                fontWeight: FontWeight.w700,
                                fontSize: 21,
                                letterSpacing: -0.5,
                              ),
                            ),
                            if (routes.length > 1) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  diffLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: diffMin <= 0
                                        ? const Color(0xFF34C759)
                                        : secondaryText,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          '${FormatUtils.formatDistance(route.distanceMeters)} · ${l10n.map_eta_label} ${FormatUtils.formatEta(route.durationSeconds)}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: secondaryText,
                            fontWeight: FontWeight.w500,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
