import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:helmove/features/group_ride/domain/entities/ride_filters.dart';
import 'package:helmove/features/group_ride/presentation/bloc/discover_rides/discover_rides_bloc.dart';
import 'package:helmove/features/group_ride/presentation/bloc/discover_rides/discover_rides_event.dart';
import 'package:helmove/features/group_ride/presentation/bloc/discover_rides/discover_rides_state.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../widgets/ride_summary_card.dart';
import 'package:helmove/core/error/failure_l10n.dart';

/// [Keşfet] Grup turlarını ara + yakındakileri listele (Apple / Swiss minimal).
class DiscoverRidesPage extends StatefulWidget {
  const DiscoverRidesPage({super.key});

  @override
  State<DiscoverRidesPage> createState() => _DiscoverRidesPageState();
}

class _DiscoverRidesPageState extends State<DiscoverRidesPage> {
  final TextEditingController _searchController = TextEditingController();
  bool _resolvingLocation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DiscoverRidesBloc>().add(const DiscoverRefreshed());
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _switchToNearby() async {
    if (_resolvingLocation) return;
    setState(() => _resolvingLocation = true);
    try {
      final position = await _currentPosition();
      if (!mounted) return;
      context.read<DiscoverRidesBloc>().add(
        NearbyRequested(position.latitude, position.longitude),
      );
    } catch (e) {
      if (!mounted) return;
      context.read<DiscoverRidesBloc>().add(
        const DiscoverModeChanged(nearby: false),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: const Color(0xFF472020),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppFrostedButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.pop(),
                  ),
                  Text(
                    l10n.discoverRidesTitle,
                    style: AppTextStyles.h3.copyWith(
                      color: primaryText,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            _buildSearchBar(l10n),
            _buildModeToggle(isDark, l10n),
            _buildFilterBar(isDark, l10n),
            const SizedBox(height: 4),
            Expanded(child: _buildResults(isDark)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _searchController,
        builder: (context, value, _) => AppInputField(
          controller: _searchController,
          type: AppInputType.discover,
          size: AppInputSize.small,
          hint: l10n.discoverRidesSearchHint,
          leadingIcon: Icons.search_rounded,
          textInputAction: TextInputAction.search,
          onChanged: (q) =>
              context.read<DiscoverRidesBloc>().add(SearchQueryChanged(q)),
          suffixWidget: value.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    _searchController.clear();
                    context.read<DiscoverRidesBloc>().add(
                      const SearchQueryChanged(''),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildModeToggle(bool isDark, AppLocalizations l10n) {
    final trackBg = isDark ? AppColors.darkSurface : const Color(0xFFEEEEF1);
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final activeFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final activeBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final activeText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final inactiveText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return BlocBuilder<DiscoverRidesBloc, DiscoverRidesState>(
      buildWhen: (p, c) => p.mode != c.mode,
      builder: (context, state) {
        final isNearby = state.mode == DiscoverMode.nearby;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            height: 44,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: trackBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: hairline, width: 1),
            ),
            child: Stack(
              children: [
                AnimatedAlign(
                  alignment: isNearby
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    heightFactor: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: activeFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: activeBorder, width: 1),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.read<DiscoverRidesBloc>().add(
                            const DiscoverModeChanged(nearby: false),
                          );
                        },
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 17,
                                color: !isNearby ? activeText : inactiveText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.searchAction,
                                style: TextStyle(
                                  color: !isNearby ? activeText : inactiveText,
                                  fontWeight: !isNearby
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _resolvingLocation
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                _switchToNearby();
                              },
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _resolvingLocation
                                    ? Icons.hourglass_top_rounded
                                    : Icons.near_me_rounded,
                                size: 17,
                                color: isNearby ? activeText : inactiveText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.nearbyAction,
                                style: TextStyle(
                                  color: isNearby ? activeText : inactiveText,
                                  fontWeight: isNearby
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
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

  Widget _buildFilterBar(bool isDark, AppLocalizations l10n) {
    return BlocBuilder<DiscoverRidesBloc, DiscoverRidesState>(
      buildWhen: (p, c) =>
          p.difficulty != c.difficulty || p.ridingStyle != c.ridingStyle,
      builder: (context, state) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
          child: Row(
            children: [
              _difficultyFilter(state, isDark, l10n),
              const SizedBox(width: 8),
              _styleFilter(state, isDark, l10n),
              if (state.hasFilters) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.read<DiscoverRidesBloc>().add(
                      const FiltersChanged(),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkDangerSoftFill
                          : AppColors.lightDangerSoftFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkDangerSoftBorder
                            : AppColors.lightDangerSoftBorder,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: isDark
                              ? AppColors.darkDangerSoftText
                              : AppColors.lightDangerSoftText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.clearFilters,
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkDangerSoftText
                                : AppColors.lightDangerSoftText,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _difficultyFilter(
    DiscoverRidesState state,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final labels = {
      RideDifficulty.beginner: l10n.beginner,
      RideDifficulty.intermediate: l10n.intermediate,
      RideDifficulty.advanced: l10n.advanced,
      RideDifficulty.expert: l10n.expert,
    };
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return PopupMenuButton<RideDifficulty?>(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: hairline, width: 1),
      ),
      onSelected: (v) {
        HapticFeedback.selectionClick();
        context.read<DiscoverRidesBloc>().add(
          FiltersChanged(difficulty: v, ridingStyle: state.ridingStyle),
        );
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: null, child: Text(l10n.allDifficulties)),
        ...RideDifficulty.values.map(
          (d) => PopupMenuItem(value: d, child: Text(labels[d]!)),
        ),
      ],
      child: _filterChip(
        state.difficulty == null ? l10n.difficulty : labels[state.difficulty]!,
        active: state.difficulty != null,
        isDark: isDark,
      ),
    );
  }

  Widget _styleFilter(
    DiscoverRidesState state,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final labels = {
      RideStyle.sakin: l10n.chill,
      RideStyle.tour: l10n.tour,
      RideStyle.viraj: l10n.rideStyleCurves,
      RideStyle.sehir: l10n.city,
    };
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return PopupMenuButton<RideStyle?>(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: hairline, width: 1),
      ),
      onSelected: (v) {
        HapticFeedback.selectionClick();
        context.read<DiscoverRidesBloc>().add(
          FiltersChanged(difficulty: state.difficulty, ridingStyle: v),
        );
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: null, child: Text(l10n.allStyles)),
        ...RideStyle.values.map(
          (s) => PopupMenuItem(value: s, child: Text(labels[s]!)),
        ),
      ],
      child: _filterChip(
        state.ridingStyle == null
            ? l10n.ridingStyle
            : labels[state.ridingStyle]!,
        active: state.ridingStyle != null,
        isDark: isDark,
      ),
    );
  }

  Widget _filterChip(
    String label, {
    required bool active,
    required bool isDark,
  }) {
    final bg = active
        ? (isDark
              ? AppColors.darkPrimarySoftFill
              : AppColors.lightPrimarySoftFill)
        : (isDark ? AppColors.darkSurface : Colors.white);
    final border = active
        ? (isDark
              ? AppColors.darkPrimarySoftBorder
              : AppColors.lightPrimarySoftBorder)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.07));
    final fg = active
        ? (isDark
              ? AppColors.darkPrimarySoftText
              : AppColors.lightPrimarySoftText)
        : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 17,
            color: fg.withValues(alpha: 0.75),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(bool isDark) {
    return BlocBuilder<DiscoverRidesBloc, DiscoverRidesState>(
      builder: (context, state) {
        final showInitialLoader =
            state.status == DiscoverRidesStatus.loading && state.rides.isEmpty;
        if (showInitialLoader) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }

        if (state.status == DiscoverRidesStatus.failure && state.rides.isEmpty) {
          return _ErrorView(
            isDark: isDark,
            message: errorTextOr(
              state.error,
              AppLocalizations.of(context)!.errorOccurred,
            ),
            onRetry: () => context.read<DiscoverRidesBloc>().add(
              const DiscoverRefreshed(),
            ),
          );
        }

        if (state.rides.isEmpty) {
          return _EmptyView(isDark: isDark);
        }

        final showFooter = state.hasMore || state.isLoadingMore;
        return RefreshIndicator.adaptive(
          onRefresh: () async =>
              context.read<DiscoverRidesBloc>().add(const DiscoverRefreshed()),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (state.hasMore &&
                  !state.isLoadingMore &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 300) {
                context.read<DiscoverRidesBloc>().add(
                  const LoadMoreRequested(),
                );
              }
              return false;
            },
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.rides.length + (showFooter ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= state.rides.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  );
                }
                final ride = state.rides[i];
                return RideSummaryCard(
                  ride: ride,
                  showDistance: state.mode == DiscoverMode.nearby,
                  onTap: () => context.push(
                    '/communication/ride-detail/${ride.id}',
                    extra: ride,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool isDark;
  const _EmptyView({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkPrimarySoftFill
                  : AppColors.lightPrimarySoftFill,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 28,
              color: isDark
                  ? AppColors.darkPrimarySoftText
                  : AppColors.lightPrimarySoftText,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppLocalizations.of(context)!.noResultsFound,
            style: TextStyle(color: secondary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final bool isDark;
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({
    required this.isDark,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: dangerFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 28,
                color: dangerText,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: secondary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                AppLocalizations.of(context)!.retry,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                backgroundColor: isDark
                    ? AppColors.darkPrimarySoftFill
                    : AppColors.lightPrimarySoftFill,
                foregroundColor: isDark
                    ? AppColors.darkPrimarySoftText
                    : AppColors.lightPrimarySoftText,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: isDark
                        ? AppColors.darkPrimarySoftBorder
                        : AppColors.lightPrimarySoftBorder,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
