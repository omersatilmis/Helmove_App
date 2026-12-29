import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/enums/app_feature.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/widgets/feature_guard.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../providers/map_bloc.dart';
import '../../providers/map_event.dart';

/// Rota alt paneli aksiyon butonları (Durak ekle, Gruba gönder, Başlat/Durdur).
class RouteSheetActions extends StatelessWidget {
  final bool planningMode;

  const RouteSheetActions({super.key, required this.planningMode});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final mapState = context.watch<MapBloc>().state;
    final isNavigating = mapState.isNavigating;
    final goingToRouteStart =
        mapState.activeNavigationTarget == NavigationTarget.routeStart;
    final stopLabel = goingToRouteStart
        ? l10n.map_nav_arrived_at_start
        : l10n.map_stop_navigation;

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
    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerBorder = isDark
        ? AppColors.darkDangerSoftBorder
        : AppColors.lightDangerSoftBorder;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;

    return Row(
      children: [
        if (!isNavigating)
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 46,
              child: TextButton(
                onPressed: () =>
                    context.read<MapBloc>().add(MapAddStopViewToggled(true)),
                style: TextButton.styleFrom(
                  backgroundColor: neutralFill,
                  foregroundColor: neutralText,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: StadiumBorder(
                    side: BorderSide(color: neutralBorder, width: 1),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.map_add_stop,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      color: neutralText,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (AppFeatureFlags.showSendRouteToGroup) ...[
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: FeatureGuard(
              feature: AppFeature.routeSharing,
              tier:
                  context.watch<AuthProvider>().currentUser?.tier ??
                  UserTier.free,
              onLocked: () => context.push('/plans'),
              child: SizedBox(
                height: 46,
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    backgroundColor: neutralFill,
                    foregroundColor: neutralText,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: StadiumBorder(
                      side: BorderSide(color: neutralBorder, width: 1),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.map_send_to_group,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        color: neutralText,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ] else
          const SizedBox(width: 8),
        if (!planningMode)
          Expanded(
            flex: isNavigating ? 2 : 1,
            child: SizedBox(
              height: 46,
              child: TextButton(
                onPressed: () {
                  if (isNavigating) {
                    context.read<MapBloc>().add(MapStopNavigationPressed());
                  } else {
                    context.read<MapBloc>().add(MapStartNavigationPressed());
                  }
                },
                style: TextButton.styleFrom(
                  backgroundColor: isNavigating ? dangerFill : softFill,
                  foregroundColor: isNavigating ? dangerText : softText,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: isNavigating ? dangerBorder : softBorder,
                      width: 1,
                    ),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    isNavigating ? stopLabel : l10n.map_start_navigation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      color: isNavigating ? dangerText : softText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
