import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Özgür Sürüş kaydı başlamadan önce gelen Apple / Swiss hazırlık sheet'i.
Future<bool?> showFreeRideStartSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (_) => const _FreeRideStartSheet(),
  );
}

enum _GpsState { checking, ready, needsPermission, serviceOff }

class _FreeRideStartSheet extends StatefulWidget {
  const _FreeRideStartSheet();

  @override
  State<_FreeRideStartSheet> createState() => _FreeRideStartSheetState();
}

class _FreeRideStartSheetState extends State<_FreeRideStartSheet> {
  _GpsState _gps = _GpsState.checking;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _checkGps();
  }

  Future<void> _checkGps() async {
    if (mounted) setState(() => _gps = _GpsState.checking);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _gps = _GpsState.serviceOff);
        return;
      }
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gps = _GpsState.needsPermission);
        return;
      }
      if (mounted) setState(() => _gps = _GpsState.ready);
    } catch (_) {
      if (mounted) setState(() => _gps = _GpsState.needsPermission);
    }
  }

  Future<void> _requestPermission() async {
    setState(() => _busy = true);
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        await _checkGps();
      } else if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
      } else {
        if (mounted) setState(() => _gps = _GpsState.needsPermission);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLocationSettings() async {
    setState(() => _busy = true);
    try {
      await Geolocator.openLocationSettings();
      await _checkGps();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final sheetBg = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.94);
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.08);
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

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
            decoration: BoxDecoration(
              color: sheetBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border(top: BorderSide(color: hairline, width: 1)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: softFill,
                    shape: BoxShape.circle,
                    border: Border.all(color: softBorder, width: 1),
                  ),
                  child: Icon(
                    Icons.two_wheeler_rounded,
                    color: softText,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.freeRideSheetTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.freeRideSheetSubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 13.5,
                    height: 1.4,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 18),
                _buildGpsRow(isDark, l10n),
                const SizedBox(height: 22),
                _buildPrimaryButton(
                  l10n: l10n,
                  softFill: softFill,
                  softBorder: softBorder,
                  softText: softText,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).pop(false);
                          },
                    style: TextButton.styleFrom(
                      backgroundColor: neutralFill,
                      foregroundColor: neutralText,
                      shape: StadiumBorder(
                        side: BorderSide(color: neutralBorder, width: 1),
                      ),
                    ),
                    child: Text(
                      l10n.cancel,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGpsRow(bool isDark, AppLocalizations l10n) {
    late final Widget leading;
    late final String label;
    late final Color color;

    switch (_gps) {
      case _GpsState.checking:
        color = isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary;
        label = l10n.gpsSearching;
        leading = SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator.adaptive(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        );
      case _GpsState.ready:
        color = const Color(0xFF34C759);
        label = l10n.gpsReady;
        leading = Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Color(0xFF34C759),
            shape: BoxShape.circle,
          ),
        );
      case _GpsState.needsPermission:
        color = isDark
            ? AppColors.darkDangerSoftText
            : AppColors.lightDangerSoftText;
        label = l10n.gpsNeedsPermission;
        leading = Icon(Icons.location_off_rounded, size: 16, color: color);
      case _GpsState.serviceOff:
        color = isDark
            ? AppColors.darkDangerSoftText
            : AppColors.lightDangerSoftText;
        label = l10n.gpsServiceOff;
        leading = Icon(Icons.gps_off_rounded, size: 16, color: color);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 9),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton({
    required AppLocalizations l10n,
    required Color softFill,
    required Color softBorder,
    required Color softText,
  }) {
    late final String label;
    late final VoidCallback? onPressed;

    switch (_gps) {
      case _GpsState.checking:
        label = l10n.startAction;
        onPressed = null;
      case _GpsState.ready:
        label = l10n.startAction;
        onPressed = () {
          HapticFeedback.selectionClick();
          Navigator.of(context).pop(true);
        };
      case _GpsState.needsPermission:
        label = l10n.grantLocationPermission;
        onPressed = () {
          HapticFeedback.selectionClick();
          _requestPermission();
        };
      case _GpsState.serviceOff:
        label = l10n.openLocationService;
        onPressed = () {
          HapticFeedback.selectionClick();
          _openLocationSettings();
        };
    }

    final disabled = _busy || onPressed == null;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: TextButton(
        onPressed: disabled ? null : onPressed,
        style: TextButton.styleFrom(
          backgroundColor: softFill,
          disabledBackgroundColor: softFill.withValues(alpha: 0.5),
          foregroundColor: softText,
          disabledForegroundColor: softText.withValues(alpha: 0.5),
          shape: StadiumBorder(
            side: BorderSide(color: softBorder, width: 1),
          ),
        ),
        child: _busy
            ? SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator.adaptive(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(softText),
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
