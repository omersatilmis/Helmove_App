import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/services/models/roam_payloads.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/free_ride_notifier.dart';
import 'package:helmove/features/roaming/presentation/controller/roaming_controller.dart';
import 'package:helmove/features/roaming/presentation/widgets/roam_start_dialog.dart';
import 'package:helmove/l10n/app_localizations.dart';

class QuickActionsBottomSheet {
  static void show(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final rootContext = context;
    final router = GoRouter.of(context);
    final l10n = AppLocalizations.of(context)!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final media = MediaQuery.of(context);
            final maxSheetWidth = math.min(constraints.maxWidth - 16, 560.0);
            final scale = (maxSheetWidth / 390).clamp(0.85, 1.2);
            final horizontalPadding = (24.0 * scale).clamp(16.0, 32.0);
            final verticalPadding = (26.0 * scale).clamp(18.0, 36.0);
            final sectionGap = (24.0 * scale).clamp(16.0, 30.0);
            final titleBottomGap = (30.0 * scale).clamp(18.0, 36.0);
            final handleWidth = (40.0 * scale).clamp(30.0, 48.0);
            final handleHeight = (4.0 * scale).clamp(3.0, 5.0);
            final maxHeight = media.size.height * 0.9;

            return Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxSheetWidth,
                  maxHeight: maxHeight,
                ),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    verticalPadding,
                    horizontalPadding,
                    media.viewPadding.bottom + (16 * scale),
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular((32.0 * scale).clamp(24.0, 40.0)),
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: handleWidth,
                          height: handleHeight,
                          decoration: BoxDecoration(
                            color: colorScheme.onSurface.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        SizedBox(height: sectionGap),
                        Text(
                          // Sheet artık keşif dışında bir sürüş aksiyonu da
                          // barındırıyor (Özgür Sürüş).
                          l10n.quickActionsTitle,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h3.copyWith(
                            fontSize: (20.0 * scale).clamp(16.0, 24.0),
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: titleBottomGap),
                        _buildActionOption(
                          context,
                          icon: Icons.two_wheeler_rounded,
                          title: l10n.quickActionFreeRide,
                          subtitle: l10n.quickActionFreeRideSubtitle,
                          scale: scale,
                          onTap: () {
                            Navigator.of(context).pop();
                            // Köprü: MapPage bunu görüp MapStartFreeRide
                            // gönderir (MapBloc factory olduğu için buradan
                            // doğrudan event gönderilemez).
                            freeRideRequestNotifier.value = true;
                            router.go('/map');
                          },
                        ),
                        SizedBox(height: (12.0 * scale).clamp(8.0, 16.0)),
                        _buildActionOption(
                          context,
                          icon: Icons.groups_rounded,
                          title: l10n.quickActionDiscoverGroups,
                          subtitle: l10n.quickActionDiscoverGroupsSubtitle,
                          scale: scale,
                          onTap: () {
                            Navigator.of(context).pop();
                            router.push('/communication/discover');
                          },
                        ),
                        SizedBox(height: (12.0 * scale).clamp(8.0, 16.0)),
                        _buildActionOption(
                          context,
                          icon: Icons.alt_route_rounded,
                          title: l10n.quickActionMyRoutes,
                          subtitle: l10n.quickActionMyRoutesSubtitle,
                          scale: scale,
                          onTap: () {
                            Navigator.of(context).pop();
                            router.push('/my-routes');
                          },
                        ),
                        if (AppFeatureFlags.showRoamingMode) ...[
                          SizedBox(height: (12.0 * scale).clamp(8.0, 16.0)),
                          _buildActionOption(
                            context,
                            icon: Icons.radar_rounded,
                            title: sl<RoamingController>().isActive
                                ? l10n.roamingModeTurnOff
                                : l10n.roamingModeTitle,
                            subtitle: sl<RoamingController>().isActive
                                ? l10n.roamingModeStopSharing
                                : l10n.roamingModeSubtitle,
                            scale: scale,
                            onTap: () {
                              Navigator.of(context).pop();
                              _toggleRoaming(rootContext, router);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static const String _prefsRoamVisibility = 'roam.visibility';

  /// Gezinti modunu açar/kapatır. Açarken: konum izni → görünürlük seçimi
  /// (ilk kullanımda dialog, sonrasında hatırlanan tercih) → SignalR runtime →
  /// başlat → haritaya git.
  static Future<void> _toggleRoaming(
    BuildContext rootContext,
    GoRouter router,
  ) async {
    final roaming = sl<RoamingController>();
    // await'lerden önce yakalanır — sonrasında context'ten okumak
    // use_build_context_synchronously ihlali olurdu.
    final l10n = AppLocalizations.of(rootContext)!;

    if (roaming.isActive) {
      await roaming.stop();
      if (!rootContext.mounted) return;
      _showSnackBar(rootContext, l10n.roamingModeTurnedOff);
      return;
    }

    final hasPermission = await _ensureLocationPermission();
    if (!hasPermission) {
      if (!rootContext.mounted) return;
      _showSnackBar(
        rootContext,
        l10n.roamingModeNeedsLocation,
        isError: true,
      );
      return;
    }

    // İlk kullanımda görünürlük sor; sonrasında hatırlanan tercihi kullan.
    final prefs = await SharedPreferences.getInstance();
    final savedVisibility = prefs.getString(_prefsRoamVisibility);
    RoamVisibility? visibility;
    if (savedVisibility != null) {
      visibility = RoamVisibility.fromWire(savedVisibility);
    } else {
      if (!rootContext.mounted) return;
      visibility = await showRoamStartDialog(rootContext);
      if (visibility == null) return;
      await prefs.setString(_prefsRoamVisibility, visibility.wireValue);
    }

    // Roam* metodları callhub üzerinde — SignalR runtime'ı hazır olmalı.
    await ensureCommunicationRuntimeStarted();

    final ok = await roaming.start(visibility: visibility);
    if (!rootContext.mounted) return;
    if (ok) {
      _showSnackBar(rootContext, l10n.roamingModeTurnedOn);
      router.go('/map');
    } else {
      _showSnackBar(
        rootContext,
        l10n.roamingModeStartFailed,
        isError: true,
      );
    }
  }

  static Future<bool> _ensureLocationPermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  static void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    if (!context.mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? theme.colorScheme.error : null,
      ),
    );
  }

  static Widget _buildActionOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    double scale = 1.0,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final optionRadius = (20.0 * scale).clamp(14.0, 24.0);
    final optionPadding = (16.0 * scale).clamp(12.0, 20.0);
    final iconPadding = (12.0 * scale).clamp(8.0, 14.0);
    final iconSize = (28.0 * scale).clamp(20.0, 32.0);
    final spacing = (16.0 * scale).clamp(10.0, 18.0);
    final titleSize = (16.0 * scale).clamp(13.0, 18.0);
    final subtitleSize = (13.0 * scale).clamp(11.0, 15.0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(optionRadius),
        child: Container(
          padding: EdgeInsets.all(optionPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(optionRadius),
            border: Border.all(
              color: colorScheme.onSurface.withValues(alpha: 0.1),
              width: 1,
            ),
            color: colorScheme.onSurface.withValues(alpha: 0.03),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(iconPadding),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                    (16.0 * scale).clamp(10.0, 20.0),
                  ),
                ),
                child: Icon(icon, color: colorScheme.primary, size: iconSize),
              ),
              SizedBox(width: spacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: titleSize,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: (2.0 * scale).clamp(1.0, 4.0)),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: subtitleSize,
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: (24.0 * scale).clamp(18.0, 28.0),
                color: colorScheme.onSurface.withValues(alpha: 0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
