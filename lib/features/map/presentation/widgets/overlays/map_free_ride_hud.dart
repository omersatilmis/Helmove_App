import 'package:flutter/material.dart';

import 'package:helmove/l10n/app_localizations.dart';
import '../../../../group_ride/presentation/live_ride/live_ride_controller.dart';

/// Özgür Sürüş başlamadan önceki tam ekran "hazır ol" geri sayımı.
class MapFreeRideCountdownOverlay extends StatelessWidget {
  final int countdownValue;

  const MapFreeRideCountdownOverlay({
    super.key,
    required this.countdownValue,
  });

  @override
  Widget build(BuildContext context) {
    final label = countdownValue > 0 ? '$countdownValue' : 'GO';
    return AbsorbPointer(
      child: Container(
        color: Colors.black.withValues(alpha: 0.55),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween<double>(begin: 0.6, end: 1.0).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Text(
                label,
                key: ValueKey<int>(countdownValue),
                style: TextStyle(
                  fontSize: countdownValue > 0 ? 120 : 96,
                  fontWeight: FontWeight.w900,
                  color: countdownValue > 0 ? Colors.white : Colors.greenAccent,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              countdownValue > 0
                  ? AppLocalizations.of(context)!.getReady
                  : AppLocalizations.of(context)!.rideSafe,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Serbest sürüş kayıt göstergesi: kırmızı nokta + anlık hız + durdur.
class MapFreeRideHud extends StatelessWidget {
  final ValueNotifier<double?> speedListenable;
  final VoidCallback onStop;

  const MapFreeRideHud({
    super.key,
    required this.speedListenable,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      elevation: 6,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<double?>(
              valueListenable: speedListenable,
              builder: (context, speed, _) {
                final l10n = AppLocalizations.of(context)!;
                return Text(
                  speed != null
                      ? l10n.recordingRouteWithSpeed(
                          speed.toStringAsFixed(0),
                          l10n.speedUnitKmh,
                        )
                      : l10n.recordingRoute,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                );
              },
            ),
            const SizedBox(width: 4),
            TextButton.icon(
              onPressed: onStop,
              icon: const Icon(Icons.stop_circle_rounded, size: 20),
              label: Text(AppLocalizations.of(context)!.finishAction),
              style: TextButton.styleFrom(
                foregroundColor: cs.error,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aktif grup sürüşü canlı konum / rota paylaşım paneli.
class MapLiveRidePanel extends StatelessWidget {
  final LiveRideController liveRide;
  final VoidCallback onPublishRoute;

  const MapLiveRidePanel({
    super.key,
    required this.liveRide,
    required this.onPublishRoute,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final riderCount = liveRide.riders.length;
    final sharing = liveRide.isSharingLocation;
    final showPublish = liveRide.isOrganizer;

    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      elevation: 6,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.groups_rounded, size: 20, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(
                    '$riderCount',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: sharing
                  ? AppLocalizations.of(context)!.locationSharingOn
                  : AppLocalizations.of(context)!.locationSharingOff,
              onPressed: () => liveRide.setSharing(!sharing),
              icon: Icon(
                sharing
                    ? Icons.location_on_rounded
                    : Icons.location_off_rounded,
                color: sharing ? cs.primary : cs.error,
              ),
            ),
            if (showPublish)
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 4),
                child: TextButton.icon(
                  onPressed: onPublishRoute,
                  icon: const Icon(Icons.alt_route_rounded, size: 18),
                  label: Text(AppLocalizations.of(context)!.shareRouteTitle),
                  style: TextButton.styleFrom(
                    foregroundColor: cs.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
