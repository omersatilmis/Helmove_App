import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/group_ride/domain/entities/group_ride_entity.dart';
import 'package:helmove/features/group_ride/domain/entities/group_ride_status.dart';
import '../dialogs/group_page_actions.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [Yaşam döngüsü] Grup sürüşü durum kapsülü + organizatör kontrolleri
/// (Apple / Swiss minimal, Soft Tinted `999px`).
class GroupLifecycleSection extends StatelessWidget {
  final GroupRideEntity? rideDetails;
  final int? currentUserId;

  const GroupLifecycleSection({
    super.key,
    required this.rideDetails,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final ride = rideDetails;
    if (ride == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final status = parseGroupRideStatus(ride.status);
    final isOrganizer = currentUserId != null && ride.adminId == currentUserId;
    final visual = _statusVisual(status, isDark, l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStatusBadge(visual, ride, status, isDark),
        if (status.isTerminal) ...[
          const SizedBox(height: 12),
          _buildTerminalBanner(visual, status, isDark, l10n),
        ],
        if (isOrganizer && !status.isTerminal) ...[
          const SizedBox(height: 10),
          _buildOrganizerControls(context, ride, status, isDark),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStatusBadge(
    _StatusVisual visual,
    GroupRideEntity ride,
    GroupRideStatus status,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: visual.color.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: visual.color.withValues(alpha: isDark ? 0.34 : 0.26),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(visual.icon, color: visual.color, size: 14),
          const SizedBox(width: 5),
          Text(
            visual.label,
            style: AppTextStyles.bodySmall.copyWith(
              color: visual.color,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
          if (status.isStartable) ...[
            const SizedBox(width: 7),
            Text(
              _formatDateTime(ride.startDateTime),
              style: AppTextStyles.bodySmall.copyWith(
                color: visual.color.withValues(alpha: 0.78),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTerminalBanner(
    _StatusVisual visual,
    GroupRideStatus status,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final message = status == GroupRideStatus.completed
        ? l10n.rideCompletedNotice
        : l10n.rideCancelledNotice;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: visual.color.withValues(alpha: isDark ? 0.10 : 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: visual.color.withValues(alpha: isDark ? 0.26 : 0.20),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(visual.icon, color: visual.color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: visual.color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrganizerControls(
    BuildContext context,
    GroupRideEntity ride,
    GroupRideStatus status,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final primaryFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final primaryBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final primaryText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    final neutralFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final neutralText = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerBorder = isDark
        ? AppColors.darkDangerSoftBorder
        : AppColors.lightDangerSoftBorder;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;

    if (status.isLive) {
      return SizedBox(
        width: double.infinity,
        height: 40,
        child: TextButton.icon(
          onPressed: () {
            HapticFeedback.selectionClick();
            GroupPageActions.completeRide(context: context, rideId: ride.id);
          },
          icon: const Icon(Icons.flag_rounded, size: 17),
          label: Text(
            l10n.endRideTitle,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          style: TextButton.styleFrom(
            backgroundColor: primaryFill,
            foregroundColor: primaryText,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: StadiumBorder(
              side: BorderSide(color: primaryBorder, width: 1),
            ),
          ),
        ),
      );
    }

    Widget compactPill({
      required VoidCallback onTap,
      required IconData icon,
      required String label,
      required Color fill,
      required Color border,
      required Color fg,
      bool bold = false,
      double iconSize = 15,
    }) {
      return SizedBox(
        height: 38,
        child: TextButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          style: TextButton.styleFrom(
            backgroundColor: fill,
            foregroundColor: fg,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: StadiumBorder(
              side: BorderSide(color: border, width: 1),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: iconSize, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 4,
          child: compactPill(
            onTap: () => GroupPageActions.startRide(
              context: context,
              rideId: ride.id,
            ),
            icon: Icons.play_arrow_rounded,
            label: l10n.startRideTitle,
            fill: primaryFill,
            border: primaryBorder,
            fg: primaryText,
            bold: true,
            iconSize: 18,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: compactPill(
            onTap: () => GroupPageActions.postponeRide(
              context: context,
              rideId: ride.id,
            ),
            icon: Icons.schedule_rounded,
            label: l10n.postponeAction,
            fill: neutralFill,
            border: neutralBorder,
            fg: neutralText,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: compactPill(
            onTap: () => GroupPageActions.cancelRide(
              context: context,
              rideId: ride.id,
            ),
            icon: Icons.close_rounded,
            label: l10n.cancelAction,
            fill: dangerFill,
            border: dangerBorder,
            fg: dangerText,
          ),
        ),
      ],
    );
  }

  _StatusVisual _statusVisual(
    GroupRideStatus status,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final neutral =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softOrange = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final softRed = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;

    switch (status) {
      case GroupRideStatus.planning:
        return _StatusVisual(
          l10n.rideStatusPlanning,
          neutral,
          Icons.event_note_rounded,
        );
      case GroupRideStatus.active:
        return _StatusVisual(
          l10n.rideStatusReady,
          const Color(0xFF0A84FF), // iOS System Blue
          Icons.check_circle_outline_rounded,
        );
      case GroupRideStatus.inProgress:
        return _StatusVisual(
          l10n.rideStatusLive,
          const Color(0xFF34C759), // iOS System Green
          Icons.sensors_rounded,
        );
      case GroupRideStatus.completed:
        return _StatusVisual(
          l10n.rideStatusCompleted,
          neutral,
          Icons.flag_rounded,
        );
      case GroupRideStatus.cancelled:
        return _StatusVisual(
          l10n.rideStatusCancelled,
          softRed,
          Icons.cancel_rounded,
        );
      case GroupRideStatus.postponed:
        return _StatusVisual(
          'Ertelendi',
          softOrange,
          Icons.schedule_rounded,
        );
      case GroupRideStatus.unknown:
        return _StatusVisual(
          'Bilinmiyor',
          neutral,
          Icons.help_outline_rounded,
        );
    }
  }

  String _formatDateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _StatusVisual {
  final String label;
  final Color color;
  final IconData icon;
  const _StatusVisual(this.label, this.color, this.icon);
}
