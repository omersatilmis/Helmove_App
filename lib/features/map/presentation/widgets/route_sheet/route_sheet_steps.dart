import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/format_utils.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../domain/entities/route_step_entity.dart';
import '../../providers/map_bloc.dart';
import '../../providers/map_event.dart';

/// Açılır-kapanır rota adımları (turn-by-turn talimatlar) kartı.
class RouteSheetSteps extends StatelessWidget {
  final List<RouteStepEntity> steps;
  final int? selectedStepIndex;
  final bool expanded;
  final VoidCallback onToggleExpanded;

  const RouteSheetSteps({
    super.key,
    required this.steps,
    required this.selectedStepIndex,
    required this.expanded,
    required this.onToggleExpanded,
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
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final canExpandSteps = steps.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          children: [
            InkWell(
              onTap: canExpandSteps ? onToggleExpanded : null,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      l10n.map_route_steps_title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 22,
                      color: canExpandSteps
                          ? secondaryText
                          : secondaryText.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: _buildStepsList(context, l10n, colorScheme),
              crossFadeState: expanded && canExpandSteps
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
              sizeCurve: Curves.easeOutCubic,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepsList(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    if (steps.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          l10n.map_no_steps_found,
          style: AppTextStyles.bodySmall.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        final isSelected = selectedStepIndex == index;
        final isWarning = _isWarningStep(step);

        final title = step.instruction?.trim().isNotEmpty == true
            ? step.instruction!
            : (step.name?.trim().isNotEmpty == true
                  ? step.name!
                  : l10n.map_step_number(index + 1));

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.read<MapBloc>().add(MapRouteStepSelected(index)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? colorScheme.primaryContainer.withValues(alpha: 0.3)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  _iconForStep(step),
                  size: 28,
                  color: isSelected
                      ? colorScheme.primary
                      : (isWarning ? colorScheme.error : colorScheme.onSurface),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: colorScheme.onSurface,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            '${FormatUtils.formatDistance(step.distanceMeters)} - ${FormatUtils.formatDuration(step.durationSeconds)}',
                            style: AppTextStyles.regular.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          if (isWarning) ...[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: colorScheme.error,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.map_warning,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: colorScheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _iconForStep(RouteStepEntity step) {
    final type = step.maneuverType?.toLowerCase() ?? '';
    final modifier = step.maneuverModifier?.toLowerCase() ?? '';

    if (type == 'depart') return Icons.my_location_rounded;
    if (type == 'arrive') return Icons.location_on_rounded;
    if (type == 'roundabout') return Icons.roundabout_right;
    if (type == 'uturn') return Icons.u_turn_right;

    if (modifier.contains('left')) return Icons.turn_left_rounded;
    if (modifier.contains('right')) return Icons.turn_right_rounded;
    if (modifier.contains('straight')) return Icons.straight_rounded;
    if (modifier.contains('slight right')) {
      return Icons.turn_slight_right_rounded;
    }
    if (modifier.contains('slight left')) return Icons.turn_slight_left_rounded;

    return Icons.straight_rounded;
  }

  bool _isWarningStep(RouteStepEntity step) {
    final type = step.maneuverType?.toLowerCase() ?? '';
    return type == 'roundabout' ||
        type == 'uturn' ||
        type == 'merge' ||
        type == 'fork';
  }
}
