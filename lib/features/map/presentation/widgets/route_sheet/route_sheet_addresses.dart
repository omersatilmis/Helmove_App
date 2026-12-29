import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/map/presentation/location_label_l10n.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../domain/entities/location_entity.dart';
import '../../providers/map_bloc.dart';
import '../../providers/map_event.dart';

/// Tek birleşik başlangıç / duraklar / hedef kartı (sürükle-bırak sıralama,
/// yön değiştirme ve başlangıç düzenleme dahil).
class RouteSheetAddresses extends StatelessWidget {
  final LocationEntity? startPoint;
  final List<LocationEntity> stops;
  final LocationEntity? endPoint;
  final VoidCallback onSwapEndpoints;
  final VoidCallback onEditOrigin;

  const RouteSheetAddresses({
    super.key,
    required this.startPoint,
    required this.stops,
    required this.endPoint,
    required this.onSwapEndpoints,
    required this.onEditOrigin,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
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

    final allPoints = <LocationEntity>[
      ?startPoint,
      ...stops,
      ?endPoint,
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.map_route_stops_title.toUpperCase(),
                style: AppTextStyles.bodySmall.copyWith(
                  color: secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              if (startPoint != null && endPoint != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: softFill,
                    shape: CircleBorder(
                      side: BorderSide(color: softBorder, width: 1),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onSwapEndpoints,
                      child: SizedBox(
                        width: 30,
                        height: 30,
                        child: Icon(
                          Icons.swap_vert_rounded,
                          size: 17,
                          color: softText,
                        ),
                      ),
                    ),
                  ),
                ),
              BlocBuilder<MapBloc, MapState>(
                buildWhen: (p, c) =>
                    p.routeNeedsUpdate != c.routeNeedsUpdate ||
                    p.isRouting != c.isRouting,
                builder: (context, state) {
                  final isEnabled = state.routeNeedsUpdate && !state.isRouting;
                  final buttonText = state.isRouting
                      ? l10n.map_route_refreshing
                      : l10n.map_route_refresh;

                  if (!isEnabled && !state.isRouting) {
                    return const SizedBox.shrink();
                  }

                  return InkWell(
                    onTap: isEnabled
                        ? () {
                            HapticFeedback.selectionClick();
                            context.read<MapBloc>().add(MapRouteRequested());
                          }
                        : null,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: softFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: softBorder, width: 1),
                      ),
                      child: Text(
                        buttonText,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: softText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (startPoint != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: onEditOrigin,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 16,
                      color: secondaryText,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (allPoints.isNotEmpty)
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allPoints.length,
              proxyDecorator: (child, index, animation) {
                return AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) {
                    final animValue = Curves.easeInOut.transform(
                      animation.value,
                    );
                    final elevation = animValue * 4;
                    return Material(
                      elevation: elevation,
                      color: elevation > 0
                          ? colorScheme.surfaceContainerHighest.withValues(
                              alpha: 0.8,
                            )
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: child,
                    );
                  },
                  child: child,
                );
              },
              onReorderItem: (oldIndex, newIndex) {
                context.read<MapBloc>().add(
                  MapStopsReordered(oldIndex: oldIndex, newIndex: newIndex),
                );
              },
              itemBuilder: (context, index) {
                final point = allPoints[index];
                final isFirst = index == 0;
                final isLast = index == allPoints.length - 1;

                return Column(
                  key: ValueKey('point_${point.label}_$index'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ReorderableDragStartListener(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Icon(
                              Icons.drag_handle_rounded,
                              size: 20,
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                isFirst
                                    ? Icons.radio_button_checked
                                    : (isLast
                                          ? Icons.location_on
                                          : Icons.trip_origin_rounded),
                                size: isLast ? 18 : 16,
                                color: isLast
                                    ? colorScheme.primary
                                    : (isFirst
                                          ? colorScheme.onSurfaceVariant
                                          : colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.7)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  point.label.displayLabel(l10n),
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: isFirst || isLast
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    fontSize: isFirst || isLast ? 14 : 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (!isLast)
                      Padding(
                        padding: const EdgeInsets.only(left: 39),
                        child: Container(
                          width: 2,
                          height: 20,
                          decoration: BoxDecoration(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.3,
                            ),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
