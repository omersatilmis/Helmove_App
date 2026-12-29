import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point, Position;
import 'package:intl/intl.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/features/map/presentation/models/route_plan_result.dart';
import 'package:helmove/features/gpx/data/gpx_writer.dart';
import 'package:helmove/features/gpx/presentation/gpx_export_action.dart';
import 'package:helmove/features/map/presentation/models/route_planner_args.dart';
import 'package:helmove/features/my_routes/domain/entities/saved_route_entity.dart';
import 'package:helmove/features/my_routes/presentation/providers/saved_route_provider.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/presentation/bloc/route_detail/route_detail_bloc.dart';
import 'package:helmove/features/routes/presentation/route_type_l10n.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/presentation/share_card_page.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/features/routes/presentation/widgets/edit_route_sheet.dart';
import 'package:helmove/features/routes/presentation/widgets/route_comments_sheet.dart';
import 'package:helmove/features/routes/presentation/widgets/route_stats_grid.dart';
import 'package:helmove/core/error/failure_l10n.dart';

/// [Rotalar] Paylaşılan rota detayı — kapak galerisi (harita + fotoğraflar,
/// kaydırmalı, tam ekran zoom), istatistikler, rota sahibi kartı,
/// "Bu Rotayı Planla".
///
/// extra ile summary gelirse kapak/başlık anında çizilir; tam veri
/// (riderStats vb.) RouteDetailBloc'un GET'i ile tamamlanır.
class RouteDetailPage extends StatefulWidget {
  final int routeId;
  final SharedRouteEntity? summary;

  const RouteDetailPage({super.key, required this.routeId, this.summary});

  @override
  State<RouteDetailPage> createState() => _RouteDetailPageState();
}

class _RouteDetailPageState extends State<RouteDetailPage> {
  int? _myUserId;
  bool _isSaving = false;

  static final RegExp _rawCoordPattern = RegExp(
    r'^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$',
  );

  @override
  void initState() {
    super.initState();
    sl<AuthLocalDataSource>().getUserId().then((id) {
      if (mounted) setState(() => _myUserId = id);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final savedProvider = context.read<SavedRouteProvider>();
    final existing = _findSavedRoute(savedProvider.routes, route);

    setState(() => _isSaving = true);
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
          name: route.title,
          startLabel: route.startCity?.trim().isNotEmpty == true
              ? route.startCity!.trim()
              : route.title,
          startLat: route.startLat,
          startLng: route.startLng,
          endLabel: route.endCity?.trim().isNotEmpty == true
              ? route.endCity!.trim()
              : route.title,
          endLat: route.endLat,
          endLng: route.endLng,
          stops: const [],
          routeGeometry: route.polyline ?? '',
          distanceMeters: route.distanceKm * 1000,
          durationSeconds: route.durationSeconds,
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RouteDetailBloc, RouteDetailState>(
      listener: (context, state) {
        if (state.status == RouteDetailStatus.deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.routeRemoved)),
          );
          context.pop(true); // feed'e "silindi" bilgisi döner
        } else if (state.error != null &&
            state.status != RouteDetailStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveErrorText(state.error, AppLocalizations.of(context)!)),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final route = state.route ?? widget.summary;
        final isOwner = route != null &&
            _myUserId != null &&
            route.owner.id == _myUserId;

        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          backgroundColor: isDark
              ? AppColors.darkBackground
              : const Color(0xFFF6F6F8),
          body: route == null
              ? _buildLoadingOrError(state)
              : _buildContent(context, route, state, isOwner),
        );
      },
    );
  }

  Widget _buildLoadingOrError(RouteDetailState state) {
    if (state.status == RouteDetailStatus.failure) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  errorTextOr(state.error, AppLocalizations.of(context)!.routeLoadFailed),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.read<RouteDetailBloc>().add(
                    RouteDetailRequested(widget.routeId),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(AppLocalizations.of(context)!.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildContent(
    BuildContext context,
    SharedRouteEntity route,
    RouteDetailState state,
    bool isOwner,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return CustomScrollView(
      slivers: [
        _CoverAppBar(
          imageUrl: route.routeImageUrl,
          photos: route.photos,
          actions: [
            // GPX dışa aktarma herkese açık (rota zaten public); düzenle/sil
            // yalnız sahibine. Geometri detay yanıtıyla gelir — henüz
            // yüklenmediyse (feed'den gelen özet) seçenek gizlenir.
            if (isOwner || (route.polyline?.isNotEmpty ?? false))
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'gpx') _exportGpx(context, route);
                  if (v == 'edit') _editRoute(context, route);
                  if (v == 'delete') _confirmDelete(context);
                },
                itemBuilder: (_) => [
                  if (route.polyline?.isNotEmpty ?? false)
                    PopupMenuItem(
                      value: 'gpx',
                      child: Row(
                        children: [
                          const Icon(Icons.download_outlined, size: 20),
                          const SizedBox(width: 8),
                          Text(AppLocalizations.of(context)!.exportAsGpx),
                        ],
                      ),
                    ),
                  if (isOwner) ...[
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(AppLocalizations.of(context)!.edit),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(AppLocalizations.of(context)!.removeRoute),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            // Sayfa root navigator'da full-screen açılır (bottom bar yok);
            // yalnız cihaz safe-area'sı + nefes payı yeterli.
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTitleBlock(colorScheme, route),
                const SizedBox(height: 14),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                ),
                const SizedBox(height: 4),
                _buildActionRow(context, colorScheme, route),
                const SizedBox(height: 12),
                _RatingSection(route: route, isOwner: isOwner),
                const SizedBox(height: 16),
                RouteStatsGrid(route: route),
                const SizedBox(height: 16),
                _OwnerCard(route: route),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: Builder(
                    builder: (context) {
                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      return TextButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _planThisRoute(context, route);
                        },
                        icon: const Icon(Icons.alt_route_rounded, size: 20),
                        label: Text(
                          AppLocalizations.of(context)!.planThisRoute,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: isDark
                              ? AppColors.darkPrimarySoftFill
                              : AppColors.lightPrimarySoftFill,
                          foregroundColor: isDark
                              ? AppColors.darkPrimarySoftText
                              : AppColors.lightPrimarySoftText,
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: isDark
                                  ? AppColors.darkPrimarySoftBorder
                                  : AppColors.lightPrimarySoftBorder,
                              width: 1,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTitleBlock(ColorScheme colorScheme, SharedRouteEntity route) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final pillBg = isDark
        ? AppColors.darkSurfaceContainer
        : const Color(0xFFF2F2F5);
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    final startCity = route.startCity?.trim() ?? '';
    final endCity = route.endCity?.trim() ?? '';
    final startLocation = (startCity.isNotEmpty &&
            !_rawCoordPattern.hasMatch(startCity))
        ? startCity
        : ((endCity.isNotEmpty && !_rawCoordPattern.hasMatch(endCity))
            ? endCity
            : null);

    final h = route.duration.inHours;
    final m = route.duration.inMinutes.remainder(60);
    final durationLabel = h > 0 ? '${h}s $m dk' : '$m dk';
    final distanceLabel = '${route.distanceKm.toStringAsFixed(1)} km';

    final subtitle = (route.description?.trim().isNotEmpty == true &&
            !_rawCoordPattern.hasMatch(route.description!.trim()))
        ? route.description!.trim()
        : (route.routeLabel.trim().isNotEmpty &&
                  !_rawCoordPattern.hasMatch(route.routeLabel.trim())
              ? route.routeLabel.trim()
              : '');

    Widget infoPill(IconData icon, String label) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: pillBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: pillBorder, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: secondaryText),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: primaryText.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                route.title,
                style: AppTextStyles.h2.copyWith(
                  fontSize: 23,
                  color: primaryText,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _formatDate(context, route.createdAt),
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: secondaryText,
              ),
            ),
          ],
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTextStyles.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.4,
              color: secondaryText,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            if (startLocation != null)
              infoPill(Icons.location_on_outlined, startLocation),
            infoPill(Icons.timer_outlined, durationLabel),
            infoPill(Icons.add_road_rounded, distanceLabel),
          ],
        ),
        if (route.routeTypes.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: route.routeTypes
                .map(
                  (t) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkPrimarySoftFill
                          : AppColors.lightPrimarySoftFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkPrimarySoftBorder
                            : AppColors.lightPrimarySoftBorder,
                      ),
                    ),
                    child: Text(
                      t.label(AppLocalizations.of(context)!),
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkPrimarySoftText
                            : AppColors.lightPrimarySoftText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildActionRow(
    BuildContext context,
    ColorScheme colorScheme,
    SharedRouteEntity route,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final savedColor = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final savedRoutes = context.watch<SavedRouteProvider>().routes;
    final isSaved = _findSavedRoute(savedRoutes, route) != null;
    final isTr = Localizations.localeOf(context).languageCode == 'tr';

    return Row(
      children: [
        _DetailAction(
          icon: route.likedByMe
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          color: route.likedByMe ? const Color(0xFFFF4D5A) : secondaryText,
          label: route.likeCount > 0
              ? '${route.likeCount}'
              : AppLocalizations.of(context)!.like,
          onTap: () {
            HapticFeedback.lightImpact();
            context.read<RouteDetailBloc>().add(const RouteDetailLikeToggled());
          },
        ),
        const SizedBox(width: 4),
        _DetailAction(
          icon: Icons.chat_bubble_outline_rounded,
          color: secondaryText,
          label: route.commentCount > 0
              ? '${route.commentCount}'
              : (isTr ? 'Yorum Yap' : AppLocalizations.of(context)!.comment),
          onTap: () {
            HapticFeedback.selectionClick();
            final bloc = context.read<RouteDetailBloc>();
            RouteCommentsSheet.show(
              context,
              routeId: route.id,
              routeOwnerId: route.owner.id,
              myUserId: _myUserId,
              onCountChanged: (count) =>
                  bloc.add(RouteDetailCommentCountChanged(count)),
            );
          },
        ),
        const Spacer(),
        _DetailAction(
          icon: Icons.share_outlined,
          color: secondaryText,
          label: '',
          onTap: () {
            HapticFeedback.selectionClick();
            ShareCardPage.open(
              context,
              load: () async => ShareCardData.fromSharedRoute(route),
              fileBaseName: route.title,
            );
          },
        ),
        _DetailAction(
          icon: isSaved
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          color: isSaved ? savedColor : secondaryText,
          label: '',
          onTap: _isSaving ? () {} : () => _toggleSaveRoute(route),
        ),
      ],
    );
  }

  /// Paylaşılan rotanın başlangıç/bitişiyle rota planlayıcıyı açar.
  /// Kullanıcı "Bu rotayı kullan" derse sonuç kaydedilir.
  Future<void> _planThisRoute(BuildContext context, SharedRouteEntity route) async {
    final args = RoutePlannerArgs(
      start: LocationEntity(
        point: Point(coordinates: Position(route.startLng, route.startLat)),
        label: route.startCity ?? AppLocalizations.of(context)!.routeStart,
      ),
      end: LocationEntity(
        point: Point(coordinates: Position(route.endLng, route.endLat)),
        label: route.endCity ?? AppLocalizations.of(context)!.routeEnd,
      ),
    );
    final result = await context.push<RoutePlanResult>(
      '/communication/route-planner',
      extra: args,
    );
    if (result == null || !context.mounted) return;

    // Taslak (id: 0) — backend kaydedip id + routeImageUrl'lü halini döner.
    final draft = SavedRouteEntity(
      id: 0,
      startLabel: result.startLabel,
      startLat: result.startLat,
      startLng: result.startLng,
      endLabel: result.endLabel,
      endLat: result.endLat,
      endLng: result.endLng,
      stops: result.stops
          .map((s) => SavedRouteStop(lat: s.lat, lng: s.lng, label: s.label))
          .toList(),
      routeGeometry: result.routeGeometry,
      distanceMeters: result.distanceMeters,
      durationSeconds: result.durationSeconds,
      savedAt: DateTime.now(),
    );

    try {
      await context.read<SavedRouteProvider>().save(draft);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.routeSavedToMyRoutes),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Paylaşılan rotayı GPX `<rte>` olarak dışa aktarır (Plus).
  ///
  /// Backend polyline'ı sadeleştirdiği için çıktı "yaklaşık güzergâh"tır;
  /// bu not GPX `<desc>` alanına yazılır.
  Future<void> _exportGpx(BuildContext context, SharedRouteEntity route) async {
    await exportGpx(
      context,
      fileBaseName: route.title,
      buildXml: () async => GpxWriter.fromSharedRoute(route),
    );
  }

  /// Sahibi rota metaverisini düzenler (PATCH); güncel hali state'e yazılır.
  Future<void> _editRoute(
    BuildContext context,
    SharedRouteEntity route,
  ) async {
    final bloc = context.read<RouteDetailBloc>();
    final updated = await EditRouteSheet.show(context, route: route);
    if (updated == null) return;
    bloc.add(RouteDetailRouteUpdated(updated));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.routeUpdated)),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<RouteDetailBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.removeRoute),
        content: Text(AppLocalizations.of(context)!.removeRouteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.giveUp),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(AppLocalizations.of(context)!.removeAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      bloc.add(const RouteDetailDeleteRequested());
    }
  }

  /// Ay adları elle listelenmez — intl aktif dilin kısaltmalarını verir.
  static String _formatDate(BuildContext context, DateTime d) {
    return DateFormat(
      'd MMM yyyy',
      Localizations.localeOf(context).languageCode,
    ).format(d.toLocal());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Kapak galerisi — sayfa 0: harita, sayfa 1..n: kullanıcı fotoğrafları.
// Sağa kaydırmalı, altta nokta göstergesi (foto yoksa tek sayfa, nokta yok).
// ─────────────────────────────────────────────────────────────────────────────

class _CoverAppBar extends StatefulWidget {
  final String? imageUrl;
  final List<String> photos;
  final List<Widget> actions;
  const _CoverAppBar({
    this.imageUrl,
    this.photos = const [],
    this.actions = const [],
  });

  @override
  State<_CoverAppBar> createState() => _CoverAppBarState();
}

class _CoverAppBarState extends State<_CoverAppBar> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final pageCount = 1 + widget.photos.length; // sayfa 0 = harita

    final background = Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: pageCount,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => i == 0
              ? _buildMapPage(context, colorScheme)
              : _buildPhotoPage(context, colorScheme, widget.photos[i - 1]),
        ),
        if (pageCount > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(pageCount, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
      ],
    );

    return SliverAppBar(
      pinned: true,
      expandedHeight: 260,
      backgroundColor: colorScheme.surface,
      actions: widget.actions,
      flexibleSpace: FlexibleSpaceBar(background: background),
    );
  }

  Widget _buildMapPage(BuildContext context, ColorScheme colorScheme) {
    final url = widget.imageUrl;
    final hasImage = url != null && url.isNotEmpty;
    if (!hasImage) {
      return Container(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.motorcycle_rounded,
          size: 64,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
        ),
      );
    }
    return GestureDetector(
      onTap: () => _openFullScreenMap(context, url),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: url
                .toMapboxStaticSize(width: 800, height: 420)
                .toAbsoluteImageUrl(),
            fit: BoxFit.cover,
            placeholder: (_, _) =>
                Container(color: colorScheme.surfaceContainerHighest),
            errorWidget: (_, _, _) => Container(
              color: colorScheme.surfaceContainerHighest,
              child: Icon(
                Icons.motorcycle_rounded,
                size: 64,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.open_in_full_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPage(
    BuildContext context,
    ColorScheme colorScheme,
    String url,
  ) {
    return GestureDetector(
      onTap: () => _openFullScreenPhoto(context, url),
      child: CachedNetworkImage(
        imageUrl: url.toAbsoluteImageUrl(),
        fit: BoxFit.cover,
        placeholder: (_, _) =>
            Container(color: colorScheme.surfaceContainerHighest),
        errorWidget: (_, _, _) => Container(
          color: colorScheme.surfaceContainerHighest,
          child: Icon(
            Icons.broken_image_outlined,
            size: 48,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }

  void _openFullScreenMap(BuildContext context, String url) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: _FullScreenRouteMap(imageUrl: url),
        ),
      ),
    );
  }
}

/// Tam ekran fotoğraf görüntüleyici (pinch-zoom). Kapak galerisindeki
/// fotoğraf sayfalarından açılır.
void _openFullScreenPhoto(BuildContext context, String url) {
  Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, animation, _) => FadeTransition(
        opacity: animation,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: url.toAbsoluteImageUrl(),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Tam ekran rota görüntüleyici — GroupRideDetailPage deseni
// ─────────────────────────────────────────────────────────────────────────────

class _FullScreenRouteMap extends StatelessWidget {
  final String imageUrl;
  const _FullScreenRouteMap({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    // Mapbox Static Images tek boyut üst sınırı: 1280px.
    final hiResUrl = imageUrl
        .toMapboxStaticSize(width: 1280, height: 640)
        .toAbsoluteImageUrl();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 0.8,
            maxScale: 6.0,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: hiResUrl,
                fit: BoxFit.contain,
                placeholder: (_, _) => const Center(
                  child: CircularProgressIndicator(color: Colors.white54),
                ),
                errorWidget: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white38,
                  size: 64,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.pinch_rounded,
                        color: Colors.white60,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        AppLocalizations.of(context)!.pinchToZoom,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Rota sahibi kartı
// ─────────────────────────────────────────────────────────────────────────────

class _OwnerCard extends StatelessWidget {
  final SharedRouteEntity route;
  const _OwnerCard({required this.route});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final owner = route.owner;
    final stats = owner.riderStats;
    final avatar = owner.avatarUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: owner.id > 0
              ? () => context.push('/profile/${owner.id}')
              : null,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: hasAvatar
                      ? CachedNetworkImage(
                          imageUrl: avatar.toAbsoluteImageUrl(),
                          fit: BoxFit.cover,
                          memCacheWidth: 144,
                          memCacheHeight: 144,
                          placeholder: (_, _) => ColoredBox(
                            color: colorScheme.primary.withValues(alpha: 0.15),
                            child: Icon(
                              Icons.person_rounded,
                              color: colorScheme.primary,
                            ),
                          ),
                          errorWidget: (_, _, _) => ColoredBox(
                            color: colorScheme.primary.withValues(alpha: 0.15),
                            child: Icon(
                              Icons.person_rounded,
                              color: colorScheme.primary,
                            ),
                          ),
                        )
                      : ColoredBox(
                          color: colorScheme.primary.withValues(alpha: 0.15),
                          child: Icon(
                            Icons.person_rounded,
                            color: colorScheme.primary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      stats != null
                          ? stats.summaryLabel
                          : AppLocalizations.of(context)!.routeOwner,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Yıldız değerlendirme — sahibin paylaşım anında verdiği puan, salt-okunur
// ─────────────────────────────────────────────────────────────────────────────

class _RatingSection extends StatelessWidget {
  final SharedRouteEntity route;

  /// Yıldız, ROTA SAHİBİNİN kendi rotası hakkındaki değerlendirmesidir —
  /// yalnızca paylaşım anında verilir, sonradan DEĞİŞTİRİLEMEZ. Bu bölüm
  /// herkes için salt-okunurdur; diğer sürücülerin etkileşimi beğenidir.
  final bool isOwner;

  const _RatingSection({required this.route, required this.isOwner});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    // Sahibi paylaşırken verdiği yıldızı, diğerleri sahibin değerlendirmesini
    // (averageRating ≈ sahibin puanı) görür.
    final ownerStars = isOwner
        ? (route.myRating ?? 0)
        : (route.averageRating?.round() ?? 0);
    final hasRating = ownerStars > 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Row(
        children: [
          ...List.generate(5, (i) {
            final star = i + 1;
            final filled = star <= ownerStars;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                filled ? Icons.star_rounded : Icons.star_border_rounded,
                size: 26,
                color: filled
                    ? Colors.amber
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            );
          }),
          const Spacer(),
          Flexible(
            child: Text(
              isOwner
                  ? (hasRating
                      ? AppLocalizations.of(context)!.yourRating
                      : AppLocalizations.of(context)!.notRated)
                  : (hasRating
                      ? AppLocalizations.of(context)!.ownerRating
                      : AppLocalizations.of(context)!.notRated),
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _DetailAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: color),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
