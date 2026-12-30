import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/group_ride/domain/entities/group_ride_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [Rota] Turun güzergâhının grup sayfasındaki evi (Apple / Swiss minimal).
class GroupRouteSection extends StatelessWidget {
  final GroupRideEntity? rideDetails;
  final VoidCallback onPreview;
  final VoidCallback onNavigate;

  /// Rotasız tura rota eklemek için. Yalnızca organizatöre gösterilir.
  final VoidCallback? onCreateRoute;

  /// Rota kaydediliyor mu (buton bekleme durumu).
  final bool isSavingRoute;

  const GroupRouteSection({
    super.key,
    required this.rideDetails,
    required this.onPreview,
    required this.onNavigate,
    this.onCreateRoute,
    this.isSavingRoute = false,
  });

  bool get _hasRoute {
    final geometry = rideDetails?.routeGeometry;
    return geometry != null && geometry.isNotEmpty;
  }

  String get _distanceLabel {
    final meters = rideDetails?.routeDistanceMeters;
    if (meters == null || meters <= 0) return '—';
    final km = meters / 1000;
    return km >= 10 ? '${km.round()} km' : '${km.toStringAsFixed(1)} km';
  }

  String get _durationLabel {
    final seconds = rideDetails?.routeDurationSeconds;
    if (seconds == null || seconds <= 0) return '—';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours == 0) return '$minutes dk';
    return minutes == 0 ? '$hours sa' : '$hours sa $minutes dk';
  }

  @override
  Widget build(BuildContext context) {
    final ride = rideDetails;
    if (ride == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softAccentFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softAccentBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softAccentText = isDark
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

    final imageUrl = ride.routeImageUrl;
    final hasStats =
        (ride.routeDistanceMeters ?? 0) > 0 ||
        (ride.routeDurationSeconds ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPreview();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 7,
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(
                        color: isDark
                            ? AppColors.darkSurfaceContainer
                            : const Color(0xFFF0F0F3),
                        child: const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator.adaptive(
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (_, _, _) => _ImageFallback(isDark: isDark),
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.route_rounded,
                      size: 18,
                      color: softAccentText,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.routeLabel,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (hasStats) ...[
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: neutralFill,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: hairline, width: 1),
                        ),
                        child: Text(
                          '$_distanceLabel · $_durationLabel',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: secondaryText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 11),
                _endpointRow(
                  color: const Color(0xFF34C759),
                  label: ride.startLocation,
                  textColor: primaryText,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 3.5),
                  child: Container(
                    width: 1.5,
                    height: 10,
                    color: hairline,
                  ),
                ),
                _endpointRow(
                  color: const Color(0xFFFF453A),
                  label: ride.endLocation,
                  textColor: primaryText,
                ),
                const SizedBox(height: 12),
                if (!_hasRoute)
                  _buildNoRouteActions(
                    context,
                    secondaryText: secondaryText,
                    softAccentFill: softAccentFill,
                    softAccentBorder: softAccentBorder,
                    softAccentText: softAccentText,
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: TextButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onPreview();
                            },
                            icon: const Icon(Icons.map_rounded, size: 16),
                            label: Text(
                              AppLocalizations.of(context)!.inspectRoute,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              backgroundColor: neutralFill,
                              foregroundColor: neutralText,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: neutralBorder,
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: TextButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onNavigate();
                            },
                            icon: const Icon(
                              Icons.navigation_rounded,
                              size: 16,
                            ),
                            label: Text(
                              AppLocalizations.of(context)!.navigationLabel,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              backgroundColor: softAccentFill,
                              foregroundColor: softAccentText,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: softAccentBorder,
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoRouteActions(
    BuildContext context, {
    required Color secondaryText,
    required Color softAccentFill,
    required Color softAccentBorder,
    required Color softAccentText,
  }) {
    final l10n = AppLocalizations.of(context)!;

    if (onCreateRoute == null) {
      return Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: secondaryText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.noRouteYet,
              style: AppTextStyles.bodySmall.copyWith(color: secondaryText),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.noRouteYetOrganizer,
          style: AppTextStyles.bodySmall.copyWith(color: secondaryText),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: TextButton.icon(
            onPressed: isSavingRoute
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onCreateRoute!();
                  },
            icon: isSavingRoute
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : const Icon(Icons.add_road_rounded, size: 18),
            label: Text(
              l10n.createRoute,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            style: TextButton.styleFrom(
              backgroundColor: softAccentFill,
              foregroundColor: softAccentText,
              shape: StadiumBorder(
                side: BorderSide(color: softAccentBorder, width: 1),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _endpointRow({
    required Color color,
    required String label,
    required Color textColor,
  }) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label.isEmpty ? '—' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _ImageFallback extends StatelessWidget {
  final bool isDark;
  const _ImageFallback({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isDark ? AppColors.darkSurfaceContainer : const Color(0xFFF0F0F3),
      alignment: Alignment.center,
      child: Icon(
        Icons.map_rounded,
        size: 34,
        color: (isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary)
            .withValues(alpha: 0.45),
      ),
    );
  }
}
