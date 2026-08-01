import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Özgür Sürüş kaydı başlamadan önce gelen "hazırlık" ara katmanı.
///
/// Basar basmaz kayda başlamak yerine bir onay/hazırlık anı sunar: GPS
/// durumunu gösterir, gerekirse konum iznini ister ve kullanıcı bilinçli
/// olarak "Başlat"a bastığında `true` döner. İptal / dışarı dokunma → `null`.
///
/// Hem Hızlı İşlemler'deki "Özgür Sürüş" aksiyonu hem de haritadaki kayıt
/// FAB'ı bu tek kapıdan geçer.
Future<bool?> showFreeRideStartSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    // MapPage bir shell branch'i içinde; root navigator olmadan sheet alt
    // navigasyon bar'ının ALTINDA açılır ve "Başlat" butonu menüde kaybolur.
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
      var permission = await Geolocator.checkPermission();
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
      // Kullanıcı ayarlardan dönünce durumu tazele.
      await _checkGps();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            // useSafeArea alt inset'i zaten hallediyor; sabit dip boşluğu yeter.
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
            decoration: BoxDecoration(
              color: cs.surface.withValues(alpha: 0.9),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.onSurface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.two_wheeler_rounded,
                    color: cs.primary,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.freeRideSheetTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.freeRideSheetSubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 13,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 20),
                _buildGpsRow(theme),
                const SizedBox(height: 24),
                _buildPrimaryButton(theme),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: Text(
                    l10n.cancel,
                    style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.6),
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

  Widget _buildGpsRow(ThemeData theme) {
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    late final Widget leading;
    late final String label;
    late final Color color;

    switch (_gps) {
      case _GpsState.checking:
        color = cs.onSurface.withValues(alpha: 0.6);
        label = l10n.gpsSearching;
        leading = SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        );
      case _GpsState.ready:
        color = Colors.green;
        label = l10n.gpsReady;
        leading = Container(
          width: 12,
          height: 12,
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
        );
      case _GpsState.needsPermission:
        color = cs.error;
        label = l10n.gpsNeedsPermission;
        leading = Icon(Icons.location_off_rounded, size: 16, color: color);
      case _GpsState.serviceOff:
        color = cs.error;
        label = l10n.gpsServiceOff;
        leading = Icon(Icons.gps_off_rounded, size: 16, color: color);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 10),
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    late final String label;
    late final VoidCallback? onPressed;

    switch (_gps) {
      case _GpsState.checking:
        label = l10n.startAction;
        onPressed = null;
      case _GpsState.ready:
        label = l10n.startAction;
        onPressed = () => Navigator.of(context).pop(true);
      case _GpsState.needsPermission:
        label = l10n.grantLocationPermission;
        onPressed = _requestPermission;
      case _GpsState.serviceOff:
        label = l10n.openLocationService;
        onPressed = _openLocationSettings;
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _busy ? null : onPressed,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
