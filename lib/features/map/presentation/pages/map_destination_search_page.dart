import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../providers/map_bloc.dart';
import '../providers/map_event.dart';

class MapDestinationSearchPage extends StatefulWidget {
  final bool isStart;

  const MapDestinationSearchPage({super.key, this.isStart = false});

  @override
  State<MapDestinationSearchPage> createState() =>
      _MapDestinationSearchPageState();
}

class _MapDestinationSearchPageState extends State<MapDestinationSearchPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final ValueNotifier<bool> _hasText = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
        context.read<MapBloc>().add(
          MapSearchQueryChanged(query: '', isStart: widget.isStart),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _hasText.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    final nonEmpty = val.isNotEmpty;
    if (_hasText.value != nonEmpty) {
      _hasText.value = nonEmpty;
    }
    context.read<MapBloc>().add(
      MapSearchQueryChanged(query: val, isStart: widget.isStart),
    );
  }

  void _clearField() {
    HapticFeedback.lightImpact();
    _controller.clear();
    _hasText.value = false;
    context.read<MapBloc>().add(MapSearchFieldCleared(isStart: widget.isStart));
    context.read<MapBloc>().add(
      MapSearchQueryChanged(query: '', isStart: widget.isStart),
    );
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final inputFill =
        isDark ? AppColors.darkSurfaceContainer : const Color(0xFFEEEEF1);
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softAccentText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Apple / SwiftUI kapsül arama başlığı — AppBar tema çizgisi sızmaz
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
              child: Row(
                children: [
                  Material(
                    color: cardColor,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: hairline, width: 1),
                        ),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          size: 26,
                          color: primaryText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: inputFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: hairline, width: 1),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.isStart
                                ? Icons.trip_origin_rounded
                                : Icons.search_rounded,
                            size: 19,
                            color: softAccentText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              focusNode: _focusNode,
                              textInputAction: TextInputAction.search,
                              cursorColor: AppColors.primary,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: primaryText,
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                              ),
                              decoration: InputDecoration(
                                isCollapsed: true,
                                filled: false,
                                hintText: widget.isStart
                                    ? l10n.map_search_from
                                    : l10n.map_search_to,
                                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                  color: secondaryText,
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                              ),
                              onChanged: _onChanged,
                              onSubmitted: (val) {
                                context.read<MapBloc>().add(
                                  MapSearchLocationRequested(
                                    query: val,
                                    isStart: widget.isStart,
                                  ),
                                );
                              },
                            ),
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: _hasText,
                            builder: (_, hasText, _) {
                              if (!hasText) return const SizedBox.shrink();
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _clearField,
                                child: Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.14)
                                        : Colors.black.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 13,
                                    color: secondaryText,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<MapBloc, MapState>(
                buildWhen: (p, c) =>
                    p.suggestions != c.suggestions ||
                    p.isSuggesting != c.isSuggesting ||
                    p.lastQuery != c.lastQuery ||
                    p.searchFilters != c.searchFilters,
                builder: (context, state) {
                  final hasQuery = state.lastQuery.trim().length >= 2;

                  if (!hasQuery) {
                    return _buildEmptyPrompt(
                      context,
                      isDark: isDark,
                      cardColor: cardColor,
                      hairline: hairline,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                      l10n: l10n,
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        child: _buildFilters(
                          context,
                          state.searchFilters,
                          l10n,
                          isDark,
                        ),
                      ),
                      if (state.isSuggesting)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: ClipRRect(
                            borderRadius: BorderRadius.all(
                              Radius.circular(999),
                            ),
                            child: LinearProgressIndicator(
                              minHeight: 2.5,
                              backgroundColor: Colors.transparent,
                            ),
                          ),
                        ),
                      if (!state.isSuggesting && state.suggestions.isEmpty)
                        Expanded(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildBadgeIcon(
                                  isDark: isDark,
                                  icon: Icons.location_off_rounded,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  l10n.noResultsFound,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: secondaryText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: hairline, width: 1),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    for (
                                      var i = 0;
                                      i < state.suggestions.length;
                                      i++
                                    ) ...[
                                      _SuggestionRow(
                                        label: state.suggestions[i].label,
                                        isDark: isDark,
                                        primaryText: primaryText,
                                        secondaryText: secondaryText,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          context.read<MapBloc>().add(
                                            MapSearchSuggestionSelected(
                                              location: state.suggestions[i],
                                              isStart: widget.isStart,
                                            ),
                                          );
                                          Navigator.of(context).pop();
                                        },
                                      ),
                                      if (i < state.suggestions.length - 1)
                                        Divider(
                                          height: 1,
                                          indent: 64,
                                          endIndent: 16,
                                          color: hairline,
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPrompt(
    BuildContext context, {
    required bool isDark,
    required Color cardColor,
    required Color hairline,
    required Color primaryText,
    required Color secondaryText,
    required AppLocalizations l10n,
  }) {
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        if (widget.isStart) ...[
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: hairline, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                context.read<MapBloc>().add(MapUseCurrentLocationAsStart());
                Navigator.of(context).pop();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: softFill,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.my_location_rounded,
                        color: softText,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.myCurrentLocation,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.useGpsAsStart,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: secondaryText.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 36),
        ] else
          const SizedBox(height: 48),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildBadgeIcon(
                isDark: isDark,
                icon: widget.isStart
                    ? Icons.my_location_rounded
                    : Icons.explore_rounded,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  widget.isStart ? l10n.typeStartPoint : l10n.typeDestination,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: secondaryText,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBadgeIcon({required bool isDark, required IconData icon}) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkPrimarySoftFill
            : AppColors.lightPrimarySoftFill,
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark
              ? AppColors.darkPrimarySoftBorder.withValues(alpha: 0.5)
              : AppColors.lightPrimarySoftBorder.withValues(alpha: 0.4),
        ),
      ),
      child: Icon(
        icon,
        size: 30,
        color: isDark
            ? AppColors.darkPrimarySoftText
            : AppColors.lightPrimarySoftText,
      ),
    );
  }

  Widget _buildFilters(
    BuildContext context,
    MapSearchFilters filters,
    AppLocalizations l10n,
    bool isDark,
  ) {
    final items = <(String, bool, ValueChanged<bool>)>[
      (
        l10n.map_filter_nearby,
        filters.useProximity,
        (v) => _updateFilters(context, filters.copyWith(useProximity: v)),
      ),
      (
        l10n.map_filter_this_area,
        filters.useMapBounds,
        (v) => _updateFilters(context, filters.copyWith(useMapBounds: v)),
      ),
      (
        l10n.map_filter_address,
        filters.types.contains('address'),
        (v) => _toggleType(context, filters, 'address', v),
      ),
      (
        l10n.map_filter_poi,
        filters.types.contains('poi'),
        (v) => _toggleType(context, filters, 'poi', v),
      ),
      (
        l10n.map_filter_city,
        filters.types.contains('place'),
        (v) => _toggleType(context, filters, 'place', v),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _CapsuleFilterChip(
              label: items[i].$1,
              selected: items[i].$2,
              isDark: isDark,
              onTap: () {
                HapticFeedback.selectionClick();
                items[i].$3(!items[i].$2);
              },
            ),
            if (i < items.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  void _toggleType(
    BuildContext context,
    MapSearchFilters filters,
    String type,
    bool enabled,
  ) {
    final updated = Set<String>.from(filters.types);
    if (enabled) {
      updated.add(type);
    } else {
      updated.remove(type);
    }
    _updateFilters(context, filters.copyWith(types: updated));
  }

  void _updateFilters(BuildContext context, MapSearchFilters filters) {
    context.read<MapBloc>().add(MapSearchFiltersUpdated(filters));
  }
}

class _CapsuleFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _CapsuleFilterChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark
              ? AppColors.darkPrimarySoftFill
              : AppColors.lightPrimarySoftFill)
        : (isDark ? AppColors.darkSurface : Colors.white);
    final border = selected
        ? (isDark
              ? AppColors.darkPrimarySoftBorder
              : AppColors.lightPrimarySoftBorder)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.07));
    final text = selected
        ? (isDark
              ? AppColors.darkPrimarySoftText
              : AppColors.lightPrimarySoftText)
        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border, width: 1),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: text,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  final String label;
  final bool isDark;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onTap;

  const _SuggestionRow({
    required this.label,
    required this.isDark,
    required this.primaryText,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkPrimarySoftFill
                    : AppColors.lightPrimarySoftFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.place_rounded,
                color: isDark
                    ? AppColors.darkPrimarySoftText
                    : AppColors.lightPrimarySoftText,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: primaryText,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.north_west_rounded,
              size: 17,
              color: secondaryText.withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }
}
