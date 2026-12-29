import 'dart:async';

import 'package:flutter/material.dart';
import 'package:helmove/app/bottom_bar.dart';

/// Harita içi bildirim (toast) yöneticisi.
///
/// Harita sekmesi iç içe Scaffold + extendBody kullandığından floating SnackBar
/// alt menüden kopuk, ekranın ortasına yakın beliriyordu. Bu toast her zaman
/// alt menünün hemen üstüne çizilir.
class MapToastController {
  OverlayEntry? _toastEntry;
  Timer? _toastTimer;

  void show(BuildContext context, String message) {
    if (!context.mounted) return;
    _toastTimer?.cancel();
    _toastEntry?.remove();
    _toastEntry = null;

    final theme = Theme.of(context);
    final navBarHeight = appBottomNavBarHeight(context);

    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 16,
        right: 16,
        bottom: navBarHeight + 12,
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 16),
                child: child,
              ),
            ),
            child: Material(
              color: theme.colorScheme.inverseSurface,
              borderRadius: BorderRadius.circular(12),
              elevation: 6,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onInverseSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _toastEntry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      entry.remove();
      if (_toastEntry == entry) _toastEntry = null;
    });
  }

  void dispose() {
    _toastTimer?.cancel();
    _toastTimer = null;
    _toastEntry?.remove();
    _toastEntry = null;
  }
}
