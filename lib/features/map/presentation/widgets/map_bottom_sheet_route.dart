import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart' as share_plus;

import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/my_routes/presentation/providers/saved_route_provider.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/route_entity.dart';
import '../pages/map_destination_search_page.dart';
import '../providers/map_bloc.dart';
import '../providers/map_event.dart';
import 'alternate_route_card.dart';
import 'map_bottom_sheet.dart';
import 'route_sheet/route_sheet_actions.dart';
import 'route_sheet/route_sheet_addresses.dart';
import 'route_sheet/route_sheet_businesses.dart';
import 'route_sheet/route_sheet_header.dart';
import 'route_sheet/route_sheet_steps.dart';

class MapBottomSheetRoute extends StatefulWidget {
  final List<RouteEntity> routes;
  final int selectedIndex;
  final int? selectedStepIndex;
  final LocationEntity? startPoint;
  final List<LocationEntity> stops;
  final LocationEntity? endPoint;

  /// Grup sürüşü rota planlama modu: navigasyon "Başlat" butonu gizlenir
  /// (rota MapPage'in "Bu rotayı kullan" FAB'ı ile onaylanır).
  final bool planningMode;

  const MapBottomSheetRoute({
    super.key,
    required this.routes,
    required this.selectedIndex,
    this.selectedStepIndex,
    this.startPoint,
    this.stops = const [],
    this.endPoint,
    this.planningMode = false,
  });

  @override
  State<MapBottomSheetRoute> createState() => _MapBottomSheetRouteState();
}

class _MapBottomSheetRouteState extends State<MapBottomSheetRoute> {
  bool _stepsExpanded = false;
  bool _businessExpanded = false;
  int _selectedPoiIndex = 0;
  bool _isSavingRoute = false;

  @override
  void didUpdateWidget(covariant MapBottomSheetRoute oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _stepsExpanded = false;
      _businessExpanded = false;
    }
  }

  String? _buildRouteShareLink() {
    final start = widget.startPoint;
    final end = widget.endPoint;
    if (start == null || end == null) return null;

    final stops = widget.stops
        .map(
          (stop) =>
              '${stop.point.coordinates.lat},${stop.point.coordinates.lng}',
        )
        .join('|');

    final uri = Uri(
      scheme: 'helmove',
      host: 'share',
      path: 'route',
      queryParameters: {
        'startLat': start.point.coordinates.lat.toString(),
        'startLng': start.point.coordinates.lng.toString(),
        'endLat': end.point.coordinates.lat.toString(),
        'endLng': end.point.coordinates.lng.toString(),
        'startLabel': start.label,
        'endLabel': end.label,
        if (stops.isNotEmpty) 'stops': stops,
      },
    );

    return uri.toString();
  }

  void _shareRoute() {
    final link = _buildRouteShareLink();
    if (link == null) return;
    share_plus.SharePlus.instance.share(
      share_plus.ShareParams(uri: Uri.parse(link)),
    );
  }

  void _openOriginSearch(BuildContext context) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<MapBloc>(),
          child: const MapDestinationSearchPage(isStart: true),
        ),
      ),
    );
  }

  void _swapEndpoints() {
    final start = widget.startPoint;
    final end = widget.endPoint;
    if (start == null || end == null) return;
    HapticFeedback.selectionClick();
    final bloc = context.read<MapBloc>();
    bloc.add(MapSearchSuggestionSelected(location: end, isStart: true));
    bloc.add(MapSearchSuggestionSelected(location: start, isStart: false));
  }

  SavedRouteEntity? _findSavedRoute(List<SavedRouteEntity> savedRoutes) {
    final start = widget.startPoint;
    final end = widget.endPoint;
    if (start == null || end == null) return null;
    for (final s in savedRoutes) {
      if ((s.startLat - start.point.coordinates.lat).abs() < 0.0005 &&
          (s.startLng - start.point.coordinates.lng).abs() < 0.0005 &&
          (s.endLat - end.point.coordinates.lat).abs() < 0.0005 &&
          (s.endLng - end.point.coordinates.lng).abs() < 0.0005) {
        return s;
      }
    }
    return null;
  }

  Future<void> _toggleSaveRoute(RouteEntity route) async {
    final start = widget.startPoint;
    final end = widget.endPoint;
    if (_isSavingRoute || start == null || end == null) return;
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final savedProvider = context.read<SavedRouteProvider>();
    final existing = _findSavedRoute(savedProvider.routes);

    setState(() => _isSavingRoute = true);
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
        final draft = SavedRouteEntity(
          id: 0,
          startLabel: start.label,
          startLat: start.point.coordinates.lat.toDouble(),
          startLng: start.point.coordinates.lng.toDouble(),
          endLabel: end.label,
          endLat: end.point.coordinates.lat.toDouble(),
          endLng: end.point.coordinates.lng.toDouble(),
          stops: widget.stops
              .map(
                (s) => SavedRouteStop(
                  lat: s.point.coordinates.lat.toDouble(),
                  lng: s.point.coordinates.lng.toDouble(),
                  label: s.label,
                ),
              )
              .toList(),
          routeGeometry: '',
          distanceMeters: route.distanceMeters,
          durationSeconds: route.durationSeconds.round(),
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
      if (mounted) setState(() => _isSavingRoute = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.routes.isEmpty ||
        widget.selectedIndex < 0 ||
        widget.selectedIndex >= widget.routes.length) {
      return const SizedBox.shrink();
    }

    final route = widget.routes[widget.selectedIndex];
    final snapIndex = BottomSheetStateProvider.of(context)?.snapIndex ?? 2;
    final savedRoutes = context.watch<SavedRouteProvider>().routes;
    final isSaved = _findSavedRoute(savedRoutes) != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RouteSheetHeader(
          route: route,
          isSaved: isSaved,
          onToggleSave: () => _toggleSaveRoute(route),
          onShare: _shareRoute,
          onClose: () => context.read<MapBloc>().add(MapClearRoutingRequested()),
        ),
        const SizedBox(height: 12),
        RouteSheetActions(planningMode: widget.planningMode),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: snapIndex >= 1
              ? Column(
                  key: const ValueKey('route_mid_section'),
                  children: [
                    const SizedBox(height: 14),
                    RouteSheetAddresses(
                      startPoint: widget.startPoint,
                      stops: widget.stops,
                      endPoint: widget.endPoint,
                      onSwapEndpoints: _swapEndpoints,
                      onEditOrigin: () => _openOriginSearch(context),
                    ),
                    const SizedBox(height: 14),
                    AlternateRouteCards(
                      routes: widget.routes,
                      selectedIndex: widget.selectedIndex,
                      onSelected: (index) => context.read<MapBloc>().add(
                        MapRouteSelectionChanged(index),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (AppFeatureFlags.showMapBusinesses) ...[
                      RouteSheetBusinesses(
                        expanded: _businessExpanded,
                        selectedPoiIndex: _selectedPoiIndex,
                        onToggleExpanded: () => setState(
                          () => _businessExpanded = !_businessExpanded,
                        ),
                        onTabSelected: (index) =>
                            setState(() => _selectedPoiIndex = index),
                      ),
                      const SizedBox(height: 10),
                    ],
                    RouteSheetSteps(
                      steps: route.steps,
                      selectedStepIndex: widget.selectedStepIndex,
                      expanded: _stepsExpanded,
                      onToggleExpanded: () =>
                          setState(() => _stepsExpanded = !_stepsExpanded),
                    ),
                    const SizedBox(height: 8),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
