import 'package:flutter/material.dart';

import '../controller/roaming_controller.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Harita üstü gezinti modu paneli — live ride panelinin görsel dilini izler.
/// Aktif rozet + yakındaki sürücü sayısı + kapat butonu (Faz 1 kapsamı).
class RoamModePanel extends StatelessWidget {
  final RoamingController controller;

  const RoamModePanel({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final suspended = controller.isSuspended;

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
                  Icon(
                    Icons.radar_rounded,
                    size: 20,
                    color: suspended ? cs.outline : const Color(0xFF00C853),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    suspended
                        ? AppLocalizations.of(context)!.roamingSuspended
                        : 'Gezinti • ${controller.riderCount}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: AppLocalizations.of(context)!.roamingTurnOff,
              onPressed: () => controller.stop(),
              icon: Icon(Icons.close_rounded, color: cs.error),
            ),
          ],
        ),
      ),
    );
  }
}
