import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import 'package:helmove/app/bottom_bar.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:helmove/features/content/posts/domain/entities/feed_scope.dart';
import 'package:helmove/features/gpx/data/gpx_file_service.dart';
import 'package:helmove/features/gpx/domain/gpx_exception.dart';
import 'package:helmove/features/gpx/presentation/gpx_gate.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/my_routes/presentation/providers/saved_route_provider.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/domain/repositories/routes_repository.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_bloc.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_event.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_state.dart';
import 'package:helmove/features/routes/presentation/routes_scope_l10n.dart';
import 'package:helmove/features/routes/presentation/widgets/shared_route_card.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/presentation/share_card_page.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [Rotalar] Paylaşılan rotalar feed'i — bottom bar 2. sekme.
/// Apple / SwiftUI tasarım dili: büyük başlık → kapsül arama → kayan
/// segmented control (Keşfet / Yakındakiler) → kapsül kapsam çipleri →
/// yuvarlak hairline kart listesi.
class RoutesPage extends StatefulWidget {
  const RoutesPage({super.key});

  @override
  State<RoutesPage> createState() => _RoutesPageState();
}

class _RoutesPageState extends State<RoutesPage> {
  final TextEditingController _searchController = TextEditingController();
  bool _resolvingLocation = false;
  final Set<int> _savingRouteIds = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RoutesFeedBloc>().add(const RoutesRefreshed());
      final savedProvider = context.read<SavedRouteProvider>();
      if (savedProvider.routes.isEmpty && !savedProvider.isLoading) {
        savedProvider.load();
      }
    });
  }

  SavedRouteEntity? _findSavedRoute(
    List<SavedRouteEntity> savedRoutes,
    SharedRouteEntity route,
  ) {
    for (final s in savedRoutes) {
      if ((s.name != null && s.name == route.title) ||
          ((s.startLat - route.startLat).abs() < 0.0005 &&
              (s.startLng - route.startLng).abs() < 0.0005 &&
              (s.endLat - route.endLat).abs() < 0.0005 &&
              (s.endLng - route.endLng).abs() < 0.0005)) {
        return s;
      }
    }
    return null;
  }

  Future<void> _toggleSaveRoute(SharedRouteEntity route) async {
    if (_savingRouteIds.contains(route.id)) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final savedProvider = context.read<SavedRouteProvider>();
    final existing = _findSavedRoute(savedProvider.routes, route);

    setState(() => _savingRouteIds.add(route.id));
    try {
      if (existing != null) {
        await savedProvider.delete(existing.id);
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.routeRemoved),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
      } else {
        SharedRouteEntity full = route;
        if (route.polyline == null || route.polyline!.isEmpty) {
          final result = await sl<RoutesRepository>().getRouteDetail(route.id);
          full = result.fold((_) => route, (r) => r);
        }
        final draft = SavedRouteEntity(
          id: 0,
          name: full.title,
          startLabel: full.startCity?.trim().isNotEmpty == true
              ? full.startCity!.trim()
              : full.title,
          startLat: full.startLat,
          startLng: full.startLng,
          endLabel: full.endCity?.trim().isNotEmpty == true
              ? full.endCity!.trim()
              : full.title,
          endLat: full.endLat,
          endLng: full.endLng,
          stops: const [],
          routeGeometry: full.polyline ?? '',
          distanceMeters: full.distanceKm * 1000,
          durationSeconds: full.durationSeconds,
          savedAt: DateTime.now(),
        );
        await savedProvider.save(draft);
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.routeSavedToMyRoutes),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _savingRouteIds.remove(route.id));
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _switchToNearby() async {
    if (_resolvingLocation) return;
    HapticFeedback.selectionClick();
    setState(() => _resolvingLocation = true);
    try {
      final position = await _currentPosition();
      if (!mounted) return;
      context.read<RoutesFeedBloc>().add(
        RoutesNearbyRequested(position.latitude, position.longitude),
      );
    } catch (e) {
      if (!mounted) return;
      context.read<RoutesFeedBloc>().add(
        const RoutesModeChanged(nearby: false),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  Future<Position> _currentPosition() async {
    final l10n = AppLocalizations.of(context)!;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(l10n.locationServicesDisabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(l10n.locationPermissionRequired);
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  Future<void> _importGpx() async {
    HapticFeedback.selectionClick();
    if (!await ensureGpxAccess(context)) return;
    if (!mounted) return;

    const service = GpxFileService();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;

    try {
      final document = await service.pickAndParse();
      if (document == null || !mounted) return;
      await context.push('/routes/gpx-preview', extra: document);
    } on GpxException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.gpxReadFailed)),
      );
    }
  }

  void _shareExternally(SharedRouteEntity route) {
    HapticFeedback.selectionClick();
    ShareCardPage.open(
      context,
      load: () async {
        final polyline = route.polyline;
        if (polyline != null && polyline.isNotEmpty) {
          return ShareCardData.fromSharedRoute(route);
        }
        final result = await sl<RoutesRepository>().getRouteDetail(route.id);
        return result.fold(
          (_) => ShareCardData.fromSharedRoute(route),
          (full) => ShareCardData.fromSharedRoute(full),
        );
      },
      fileBaseName: route.title,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, theme, isDark, l10n),
              _buildSearchBar(l10n),
              const SizedBox(height: 10),
              _buildModeSegmented(isDark, l10n),
              const SizedBox(height: 8),
              _buildScopeChips(isDark, l10n),
              const SizedBox(height: 6),
              Expanded(child: _buildResults(theme, isDark, l10n)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final border = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              l10n.bottomNavRoutes,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
                height: 1.1,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          Tooltip(
            message: l10n.gpxImport,
            child: Material(
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.lightBackground,
              shape: CircleBorder(
                side: BorderSide(color: border, width: 1),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _importGpx,
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Center(
                    child: _MapPlusIcon(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _searchController,
        builder: (context, value, _) => AppInputField(
          controller: _searchController,
          type: AppInputType.discover,
          size: AppInputSize.small,
          hint: l10n.routeSearchHint,
          leadingIcon: Icons.search_rounded,
          textInputAction: TextInputAction.search,
          verticalPadding: 11,
          onChanged: (q) =>
              context.read<RoutesFeedBloc>().add(RoutesQueryChanged(q)),
          suffixWidget: value.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _searchController.clear();
                    context.read<RoutesFeedBloc>().add(
                      const RoutesQueryChanged(''),
                    );
                  },
                ),
        ),
      ),
    );
  }

  /// SwiftUI Picker(.segmented) tarzı kayan tam yuvarlak mod seçici.
  Widget _buildModeSegmented(bool isDark, AppLocalizations l10n) {
    final trackFill = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurfaceContainer;
    final trackBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final thumbFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final thumbBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final activeText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final inactiveText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      buildWhen: (p, c) => p.mode != c.mode,
      builder: (context, state) {
        final isNearby = state.mode == RoutesFeedMode.nearby;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: trackFill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: trackBorder, width: 1),
            ),
            child: Stack(
              children: [
                AnimatedAlign(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment:
                      isNearby ? Alignment.centerRight : Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    heightFactor: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: thumbFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: thumbBorder, width: 1),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _SegmentTapItem(
                        icon: Icons.explore_rounded,
                        label: l10n.discoverTab,
                        selected: !isNearby,
                        activeColor: activeText,
                        inactiveColor: inactiveText,
                        onTap: () {
                          if (isNearby) {
                            HapticFeedback.selectionClick();
                            context.read<RoutesFeedBloc>().add(
                              const RoutesModeChanged(nearby: false),
                            );
                          }
                        },
                      ),
                    ),
                    Expanded(
                      child: _SegmentTapItem(
                        icon: _resolvingLocation
                            ? Icons.hourglass_top_rounded
                            : Icons.near_me_rounded,
                        label: l10n.nearbyAction,
                        selected: isNearby,
                        activeColor: activeText,
                        inactiveColor: inactiveText,
                        onTap: _resolvingLocation ? null : _switchToNearby,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Kapsam çipleri: Global / Ülkem / Arkadaşlar / Rotalarım (Soft Tinted pill).
  Widget _buildScopeChips(bool isDark, AppLocalizations l10n) {
    final activeFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final activeBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final activeText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final inactiveFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final inactiveBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final inactiveText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      buildWhen: (p, c) => p.scope != c.scope,
      builder: (context, state) {
        return SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            itemCount: FeedScope.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final scope = FeedScope.values[index];
              final isSelected = scope == state.scope;
              return GestureDetector(
                onTap: () {
                  if (!isSelected) {
                    HapticFeedback.selectionClick();
                    context.read<RoutesFeedBloc>().add(
                      RoutesScopeChanged(scope),
                    );
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? activeFill : inactiveFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected ? activeBorder : inactiveBorder,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    scope.routesLabel(l10n),
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: -0.1,
                      color: isSelected ? activeText : inactiveText,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildResults(
    ThemeData theme,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final bottomPad = appBottomNavBarHeight(context) + 16;

    return BlocBuilder<RoutesFeedBloc, RoutesFeedState>(
      builder: (context, state) {
        final showInitialLoader =
            state.status == RoutesFeedStatus.loading && state.routes.isEmpty;
        if (showInitialLoader) {
          return Center(
            child: CircularProgressIndicator.adaptive(
              backgroundColor: isDark
                  ? AppColors.darkPrimarySoftText
                  : AppColors.lightPrimarySoftText,
            ),
          );
        }

        if (state.status == RoutesFeedStatus.failure && state.routes.isEmpty) {
          return _ErrorView(
            message: errorTextOr(state.error, l10n.errorOccurred),
            onRetry: () =>
                context.read<RoutesFeedBloc>().add(const RoutesRefreshed()),
          );
        }

        if (state.routes.isEmpty) {
          return _EmptyView(isDark: isDark);
        }

        final showFooter = state.hasMore || state.isLoadingMore;
        return RefreshIndicator.adaptive(
          color: isDark
              ? AppColors.darkPrimarySoftText
              : AppColors.lightPrimarySoftText,
          onRefresh: () async {
            final bloc = context.read<RoutesFeedBloc>();
            bloc.add(const RoutesRefreshed());
            if (bloc.state.mode == RoutesFeedMode.nearby &&
                (bloc.state.lastLat == null || bloc.state.lastLng == null)) {
              return;
            }
            try {
              await bloc.stream
                  .firstWhere((s) => s.status != RoutesFeedStatus.loading)
                  .timeout(const Duration(seconds: 12));
            } catch (_) {
              // Timeout or bloc closed while refreshing.
            }
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.depth != 0) return false;
              if (state.hasMore &&
                  !state.isLoadingMore &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 300) {
                context.read<RoutesFeedBloc>().add(
                  const RoutesLoadMoreRequested(),
                );
              }
              return false;
            },
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 6, 16, bottomPad),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.routes.length + (showFooter ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= state.routes.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  );
                }
                final route = state.routes[i];
                final savedRoutes = context.watch<SavedRouteProvider>().routes;
                final isSaved = _findSavedRoute(savedRoutes, route) != null;
                return SharedRouteCard(
                  key: ValueKey(route.id),
                  route: route,
                  isSaved: isSaved,
                  isSaving: _savingRouteIds.contains(route.id),
                  onTap: () => _openDetail(route),
                  onLike: () {
                    HapticFeedback.lightImpact();
                    context.read<RoutesFeedBloc>().add(
                      RoutesToggleLike(route.id),
                    );
                  },
                  onComment: () => _openDetail(route),
                  onShare: () => _shareExternally(route),
                  onSave: () => _toggleSaveRoute(route),
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _openDetail(SharedRouteEntity route) {
    context.push('/routes/${route.id}', extra: route);
  }
}

class _MapPlusIcon extends StatelessWidget {
  final Color color;

  const _MapPlusIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Icon(Icons.map_outlined, size: 20, color: color),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkSurface
                    : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add_rounded, size: 11, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTapItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback? onTap;

  const _SegmentTapItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.1,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool isDark;
  const _EmptyView({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppColors.darkNeutralSoftFill
                    : AppColors.lightNeutralSoftFill,
                border: Border.all(
                  color: isDark
                      ? AppColors.darkNeutralSoftBorder
                      : AppColors.lightNeutralSoftBorder,
                ),
              ),
              child: Icon(
                Icons.route_rounded,
                size: 32,
                color: cs.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.noSharedRoutesYet,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.noSharedRoutesHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 14,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppColors.darkDangerSoftFill
                    : AppColors.lightDangerSoftFill,
                border: Border.all(
                  color: isDark
                      ? AppColors.darkDangerSoftBorder
                      : AppColors.lightDangerSoftBorder,
                ),
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 30,
                color: isDark
                    ? AppColors.darkDangerSoftText
                    : AppColors.lightDangerSoftText,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 14,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(AppLocalizations.of(context)!.retry),
            ),
          ],
        ),
      ),
    );
  }
}
