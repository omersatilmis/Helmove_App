import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart' as share_plus;
import '../../../../core/widgets/app_frosted_button.dart';
import '../../domain/entities/location_entity.dart';
import '../providers/map_bloc.dart';
import '../providers/map_event.dart';

class MapBottomSheetDestination extends StatelessWidget {
  final LocationEntity location;
  final bool isLoading;
  final bool canRoute;
  final bool isRouting;
  final LocationEntity? startPoint;
  final LocationEntity? endPoint;
  final List<LocationEntity> stops;
  final bool isSelectionMode;

  const MapBottomSheetDestination({
    super.key,
    required this.location,
    this.isLoading = false,
    required this.canRoute,
    this.isRouting = false,
    this.startPoint,
    this.endPoint,
    this.stops = const [],
    this.isSelectionMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final isStartSelected = startPoint != null;
    final isEndSelected = endPoint != null;
    final placeholderLabel = l10n.map_select_stop_hint;
    final subtitle =
        location.subtitle ??
        (location.context != null && location.context!.isNotEmpty
            ? location.context!.join(', ')
            : null) ??
        location.country;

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
    final neutralFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final neutralText = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                location.label == placeholderLabel
                    ? l10n.map_select_stop_hint
                    : location.label,
                style: AppTextStyles.h2.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.35,
                  color: primaryText,
                  fontSize: 21,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            if (!isSelectionMode || location.label != placeholderLabel) ...[
              if (AppFeatureFlags.showSaveDestinationButton) ...[
                _ActionIcon(
                  icon: Icons.bookmark_border_rounded,
                  tooltip: l10n.save,
                  onTap: () {},
                ),
                const SizedBox(width: 6),
              ],
              _ActionIcon(
                icon: Icons.share_outlined,
                tooltip: l10n.share,
                onTap: _shareLocation,
              ),
              const SizedBox(width: 6),
              _ActionIcon(
                icon: Icons.close_rounded,
                tooltip: l10n.cancel,
                onTap: () {
                  HapticFeedback.selectionClick();
                  final bloc = context.read<MapBloc>();
                  bloc.add(MapSelectLocation(null));
                  if (isSelectionMode) {
                    bloc.add(MapToggleStopSelectionMode(false));
                  }
                },
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        if (isLoading) ...[
          _buildSkeletonBar(secondaryText, width: double.infinity, height: 14),
          const SizedBox(height: 6),
          _buildSkeletonBar(secondaryText, width: 200, height: 14),
        ] else if (subtitle != null && subtitle.trim().isNotEmpty)
          Text(
            subtitle,
            style: AppTextStyles.bodySmall.copyWith(
              color: secondaryText,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        const SizedBox(height: 14),
        if (isSelectionMode)
          _buildSelectionButton(context, isDark)
        else
          Row(
            children: [
              Expanded(
                child: _CapsuleActionButton(
                  label: l10n.map_point_destination,
                  icon: Icons.flag_rounded,
                  fill: isEndSelected ? neutralFill : softFill,
                  border: isEndSelected ? neutralBorder : softBorder,
                  fg: isEndSelected ? neutralText : softText,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.read<MapBloc>().add(
                      MapPointSelectedFromMap(
                        point: location.point,
                        isStart: false,
                        label: location.label,
                      ),
                    );
                    context.read<MapBloc>().add(MapSelectLocation(null));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CapsuleActionButton(
                  label: l10n.map_point_origin,
                  icon: Icons.my_location_rounded,
                  fill: neutralFill,
                  border: neutralBorder,
                  fg: isStartSelected ? neutralText : primaryText,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.read<MapBloc>().add(
                      MapPointSelectedFromMap(
                        point: location.point,
                        isStart: true,
                        label: location.label,
                      ),
                    );
                    context.read<MapBloc>().add(MapSelectLocation(null));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CapsuleActionButton(
                  label: l10n.map_get_directions,
                  icon: Icons.directions_rounded,
                  isLoading: isRouting,
                  fill: canRoute ? softFill : neutralFill,
                  border: canRoute ? softBorder : neutralBorder,
                  fg: canRoute
                      ? softText
                      : secondaryText.withValues(alpha: 0.45),
                  onTap: (canRoute && !isRouting)
                      ? () {
                          HapticFeedback.selectionClick();
                          context.read<MapBloc>().add(MapRouteRequested());
                        }
                      : null,
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildSelectionButton(BuildContext context, bool isDark) {
    final l10n = AppLocalizations.of(context)!;
    final isAlreadyAdded = stops.any((stop) => _isSamePoint(stop, location));
    final isStartPoint =
        startPoint != null && _isSamePoint(startPoint!, location);
    final isEndPoint = endPoint != null && _isSamePoint(endPoint!, location);
    final isMarked = isAlreadyAdded || isStartPoint || isEndPoint;
    final isPlaceholder = location.label == l10n.map_select_stop_hint;

    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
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

    return Row(
      children: [
        Expanded(
          flex: 1,
          child: _CapsuleActionButton(
            label: l10n.back,
            fill: neutralFill,
            border: neutralBorder,
            fg: neutralText,
            onTap: () {
              HapticFeedback.selectionClick();
              context.read<MapBloc>().add(MapToggleStopSelectionMode(false));
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: _CapsuleActionButton(
            label: isMarked ? l10n.map_stop_selected : l10n.map_select_stop,
            fill: isMarked ? neutralFill : softFill,
            border: isMarked ? neutralBorder : softBorder,
            fg: isMarked ? neutralText.withValues(alpha: 0.45) : softText,
            onTap: (isMarked || isPlaceholder)
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    context.read<MapBloc>().add(MapAddStopRequested(location));
                  },
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonBar(
    Color color, {
    required double width,
    required double height,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  bool _isSamePoint(LocationEntity a, LocationEntity b) {
    const eps = 0.00001;
    return (a.point.coordinates.lng - b.point.coordinates.lng).abs() < eps &&
        (a.point.coordinates.lat - b.point.coordinates.lat).abs() < eps;
  }

  String _buildLocationShareLink() {
    final lat = location.point.coordinates.lat;
    final lng = location.point.coordinates.lng;
    final uri = Uri(
      scheme: 'helmove',
      host: 'share',
      path: 'location',
      queryParameters: {
        'lat': lat.toString(),
        'lng': lng.toString(),
        'label': location.label,
      },
    );
    return uri.toString();
  }

  void _shareLocation() {
    HapticFeedback.selectionClick();
    final link = _buildLocationShareLink();
    share_plus.SharePlus.instance.share(
      share_plus.ShareParams(uri: Uri.parse(link)),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AppFrostedButton(
        icon: icon,
        onTap: onTap,
        size: 34,
        iconSize: 17,
      ),
    );
  }
}

class _CapsuleActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color fill;
  final Color border;
  final Color fg;
  final bool isLoading;
  final VoidCallback? onTap;

  const _CapsuleActionButton({
    required this.label,
    this.icon,
    required this.fill,
    required this.border,
    required this.fg,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: fill,
          disabledBackgroundColor: fill,
          foregroundColor: fg,
          disabledForegroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: StadiumBorder(
            side: BorderSide(color: border, width: 1),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator.adaptive(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(fg),
                ),
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 15, color: fg),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
