import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../providers/map_bloc.dart';
import '../map_frosted_surface.dart';

/// Harita sağ üst dikey kontrol kapsülü (ayarlar, konumum, pusula, serbest sürüş).
class MapControlsOverlay extends StatelessWidget {
  final bool isFreeRiding;
  final bool isPlanning;
  final ValueNotifier<bool> isLoadingLocation;
  final ValueNotifier<double> compassRotation;
  final VoidCallback onSettingsPressed;
  final VoidCallback onLocatePressed;
  final VoidCallback onCompassPressed;
  final VoidCallback onStartFreeRide;

  const MapControlsOverlay({
    super.key,
    required this.isFreeRiding,
    required this.isPlanning,
    required this.isLoadingLocation,
    required this.compassRotation,
    required this.onSettingsPressed,
    required this.onLocatePressed,
    required this.onCompassPressed,
    required this.onStartFreeRide,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.08);
    final iconColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final accentColor = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    Widget controlButton({
      required VoidCallback? onTap,
      required Widget child,
      String? tooltip,
    }) {
      final btn = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      );
      return tooltip != null ? Tooltip(message: tooltip, child: btn) : btn;
    }

    return MapFrostedSurface(
      borderRadius: BorderRadius.circular(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          controlButton(
            onTap: onSettingsPressed,
            child: Icon(Icons.tune_rounded, size: 20, color: iconColor),
          ),
          Container(width: 24, height: 1, color: hairline),
          ValueListenableBuilder<bool>(
            valueListenable: isLoadingLocation,
            builder: (context, isLoading, _) {
              return controlButton(
                onTap: isLoading ? null : onLocatePressed,
                child: isLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            accentColor,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.my_location_rounded,
                        size: 20,
                        color: accentColor,
                      ),
              );
            },
          ),
          Container(width: 24, height: 1, color: hairline),
          controlButton(
            onTap: onCompassPressed,
            child: ValueListenableBuilder<double>(
              valueListenable: compassRotation,
              builder: (context, angle, child) =>
                  Transform.rotate(angle: angle, child: child),
              child: Icon(Icons.explore_rounded, size: 20, color: iconColor),
            ),
          ),
          if (!isFreeRiding && !isPlanning) ...[
            Container(width: 24, height: 1, color: hairline),
            controlButton(
              tooltip: AppLocalizations.of(context)!.startRecordingRide,
              onTap: onStartFreeRide,
              child: Icon(
                Icons.fiber_manual_record_rounded,
                size: 20,
                color: isDark
                    ? AppColors.darkDangerSoftText
                    : AppColors.lightDangerSoftText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Aktif navigasyonda kamerayı konuma kilitleyen kapsül buton.
class MapRecenterButton extends StatelessWidget {
  final VoidCallback onPressed;

  const MapRecenterButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;

    return MapFrostedSurface(
      borderRadius: BorderRadius.circular(999),
      borderColor: softBorder,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onPressed();
          },
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Icon(
              Icons.my_location_rounded,
              color: accentColor,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

/// Planlama modu kapatma butonu.
class MapPlannerCloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const MapPlannerCloseButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MapFrostedSurface(
      borderRadius: BorderRadius.circular(999),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onPressed();
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              Icons.close_rounded,
              size: 20,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Planlama modunda "Bu rotayı kullan" alt aksiyon kapsülü.
class MapUseRouteFab extends StatelessWidget {
  final VoidCallback onConfirm;

  const MapUseRouteFab({super.key, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MapBloc, MapState>(
      buildWhen: (p, c) =>
          p.routeOptions != c.routeOptions ||
          p.startPoint != c.startPoint ||
          p.endPoint != c.endPoint,
      builder: (context, state) {
        final ready =
            state.routeOptions.isNotEmpty &&
            state.startPoint != null &&
            state.endPoint != null;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final softFill = isDark
            ? AppColors.darkPrimarySoftFill
            : AppColors.lightPrimarySoftFill;
        final softBorder = isDark
            ? AppColors.darkPrimarySoftBorder
            : AppColors.lightPrimarySoftBorder;
        final softText = isDark
            ? AppColors.darkPrimarySoftText
            : AppColors.lightPrimarySoftText;

        return MapFrostedSurface(
          borderRadius: BorderRadius.circular(999),
          color: ready ? softFill : null,
          borderColor: ready ? softBorder : null,
          child: SizedBox(
            height: 50,
            child: TextButton.icon(
              onPressed: ready
                  ? () {
                      HapticFeedback.selectionClick();
                      onConfirm();
                    }
                  : null,
              icon: Icon(
                Icons.check_rounded,
                size: 20,
                color: ready
                    ? softText
                    : (isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary),
              ),
              label: Text(
                ready
                    ? AppLocalizations.of(context)!.useThisRoute
                    : AppLocalizations.of(context)!.selectRoute,
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ready
                      ? softText
                      : (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary),
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        );
      },
    );
  }
}
