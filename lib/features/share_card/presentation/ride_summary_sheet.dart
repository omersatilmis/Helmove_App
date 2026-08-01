import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point;

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/domain/share_card_options.dart';
import 'package:helmove/features/share_card/presentation/share_card_page.dart';
import 'package:helmove/features/share_card/presentation/widgets/route_trace_painter.dart';
import 'package:helmove/features/share_card/presentation/widgets/share_card_canvas.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Sürüş bittiğinde açılan özet — Strava'nın sürüş sonu ekranının karşılığı.
///
/// Önceki davranış 6 saniyelik bir snackbar'dı; kolayca kaçırılıyordu. Burada
/// üç seçenek net duruyor: Instagram'a görsel, helmove feed'ine rota, kapat.
class RideSummarySheet {
  const RideSummarySheet._();

  /// [onShareToFeed] uygulama içi rota paylaşımını açar (ShareRouteSheet) —
  /// bu dosyanın routes feature'ına bağımlı olmaması için dışarıdan verilir.
  static Future<void> show(
    BuildContext context, {
    required RideEntity ride,
    required Future<void> Function() onShareToFeed,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      // Shell branch'ler üstünde açılmalı — yoksa bottom bar sheet'in üstünde kalır.
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RideSummaryBody(ride: ride, onShareToFeed: onShareToFeed),
    );
  }
}

class _RideSummaryBody extends StatefulWidget {
  final RideEntity ride;
  final Future<void> Function() onShareToFeed;

  const _RideSummaryBody({required this.ride, required this.onShareToFeed});

  @override
  State<_RideSummaryBody> createState() => _RideSummaryBodyState();
}

class _RideSummaryBodyState extends State<_RideSummaryBody> {
  late final ShareCardData _data;
  late final List<Point> _trace;

  @override
  void initState() {
    super.initState();
    _data = ShareCardData.fromRide(widget.ride);
    // Sadeleştirme bir kez: ham nokta listesi binlerce eleman olabilir.
    _trace = prepareTrace(_data.trace);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.rideSummaryTitle,
                          style: AppTextStyles.bold.copyWith(
                            fontSize: 18,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          l10n.rideSavedSharePrompt,
                          style: AppTextStyles.medium.copyWith(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _miniPreview(),
                  const SizedBox(width: 16),
                  Expanded(child: _stats(l10n, colorScheme)),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _openCard,
                icon: const Icon(Icons.ios_share_rounded),
                label: Text(l10n.shareCardShareAction),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await widget.onShareToFeed();
                },
                icon: const Icon(Icons.public_rounded),
                label: Text(l10n.rideSummaryShareToFeed),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.rideSummaryNotNow),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sheet'i kapatıp kart önizlemesini açar. Navigator önce yakalanır —
  /// `pop` sonrası bu context ile yeni sayfa push edilemez.
  void _openCard() {
    final navigator = Navigator.of(context, rootNavigator: true);
    Navigator.of(context).pop();
    navigator.push(
      ShareCardPage.route(
        load: () async => _data,
        fileBaseName: widget.ride.title,
      ),
    );
  }

  /// Kartın küçük hali — dokunulunca tam önizlemeye gider.
  Widget _miniPreview() {
    const height = 220.0;
    return GestureDetector(
      onTap: _openCard,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: height,
          width: height * ShareCardFormat.story.aspectRatio,
          child: FittedBox(
            fit: BoxFit.contain,
            child: ShareCardCanvas(
              data: _data,
              trace: _trace,
              style: ShareCardStyle.brand,
              format: ShareCardFormat.story,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stats(AppLocalizations l10n, ColorScheme colorScheme) {
    final items = <({IconData icon, String label, String value})>[
      (
        icon: Icons.straighten_rounded,
        label: l10n.distance,
        value: formatCardDistance(_data.distanceKm),
      ),
      (
        icon: Icons.timer_outlined,
        label: l10n.statDuration,
        value: formatCardDuration(_data.durationSeconds, l10n),
      ),
      if (_data.avgSpeedKmh != null)
        (
          icon: Icons.speed_rounded,
          label: l10n.statAvgSpeed,
          value: '${formatCardSpeed(_data.avgSpeedKmh!)} ${l10n.speedUnitKmh}',
        ),
      if (_data.maxSpeedKmh != null)
        (
          icon: Icons.bolt_rounded,
          label: l10n.statMaxSpeed,
          value: '${formatCardSpeed(_data.maxSpeedKmh!)} ${l10n.speedUnitKmh}',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Icon(item.icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bold.copyWith(
                          fontSize: 17,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.medium.copyWith(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
