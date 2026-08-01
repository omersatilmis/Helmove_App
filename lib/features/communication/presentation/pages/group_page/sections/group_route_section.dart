import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/group_ride/domain/entities/group_ride_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [Rota] Turun güzergâhının grup sayfasındaki evi.
///
/// Rota eskiden tek bir "Haritada Göster" butonuyla doğrudan harita sekmesine
/// yazılıyordu ve orada asılı kalıyordu — sürüş 10 gün sonra olsa bile harita
/// sekmesi o rotayı çiziyordu. Artık rota burada özetlenir:
/// - backend'in ürettiği statik harita görseli (`routeImageUrl`),
/// - başlangıç → bitiş ve mesafe/süre,
/// - [onPreview]: salt-okunur tam ekran önizleme (harita sekmesine dokunmaz),
/// - [onNavigate]: rotayı harita sekmesine geçici olarak taşır.
class GroupRouteSection extends StatelessWidget {
  final GroupRideEntity? rideDetails;
  final VoidCallback onPreview;
  final VoidCallback onNavigate;

  /// Rotasız tura rota eklemek için. Yalnızca organizatöre gösterilir —
  /// tur oluşturulurken rota seçilmediyse rotayı ekleyecek başka bir yer yok.
  final VoidCallback? onCreateRoute;

  /// Rota kaydediliyor mu (buton bekleme durumu).
  final bool isSavingRoute;

  const GroupRouteSection({
    super.key,
    required this.rideDetails,
    required this.onPreview,
    required this.onNavigate,
    this.onCreateRoute,
    this.isSavingRoute = false,
  });

  /// Turun çizilebilir bir rotası var mı.
  bool get _hasRoute {
    final geometry = rideDetails?.routeGeometry;
    return geometry != null && geometry.isNotEmpty;
  }

  String get _distanceLabel {
    final meters = rideDetails?.routeDistanceMeters;
    if (meters == null || meters <= 0) return '—';
    final km = meters / 1000;
    return km >= 10 ? '${km.round()} km' : '${km.toStringAsFixed(1)} km';
  }

  String get _durationLabel {
    final seconds = rideDetails?.routeDurationSeconds;
    if (seconds == null || seconds <= 0) return '—';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours == 0) return '$minutes dk';
    return minutes == 0 ? '$hours sa' : '$hours sa $minutes dk';
  }

  @override
  Widget build(BuildContext context) {
    final ride = rideDetails;
    if (ride == null) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final imageUrl = ride.routeImageUrl;
    final hasStats =
        (ride.routeDistanceMeters ?? 0) > 0 ||
        (ride.routeDurationSeconds ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            GestureDetector(
              onTap: onPreview,
              child: AspectRatio(
                aspectRatio: 16 / 7,
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: colorScheme.surfaceContainerHigh,
                    child: const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => _ImageFallback(
                    colorScheme: colorScheme,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.route_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Rota',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (hasStats) ...[
                      const Spacer(),
                      Text(
                        '$_distanceLabel · $_durationLabel',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                _endpointRow(
                  colorScheme,
                  color: const Color(0xFF3DDC84),
                  label: ride.startLocation,
                ),
                const SizedBox(height: 6),
                _endpointRow(
                  colorScheme,
                  color: const Color(0xFFFF5252),
                  label: ride.endLocation,
                ),
                const SizedBox(height: 14),
                if (!_hasRoute)
                  _buildNoRouteActions(context, colorScheme)
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onPreview,
                          icon: const Icon(Icons.map_rounded, size: 18),
                          label: Text(
                            AppLocalizations.of(context)!.inspectRoute,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onNavigate,
                          icon: const Icon(Icons.navigation_rounded, size: 18),
                          label: Text(
                            AppLocalizations.of(context)!.navigationLabel,
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Rota yokken gösterilen alan.
  ///
  /// Organizatöre "Rota Oluştur", diğer katılımcılara yalnızca bilgi metni —
  /// onların yapabileceği bir şey yok, buton göstermek yanıltıcı olur.
  Widget _buildNoRouteActions(BuildContext context, ColorScheme colorScheme) {
    final l10n = AppLocalizations.of(context)!;

    if (onCreateRoute == null) {
      return Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.noRouteYet,
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.noRouteYetOrganizer,
          style: AppTextStyles.bodySmall.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isSavingRoute ? null : onCreateRoute,
            icon: isSavingRoute
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Icon(Icons.add_road_rounded, size: 18),
            label: Text(l10n.createRoute),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _endpointRow(
    ColorScheme colorScheme, {
    required Color color,
    required String label,
  }) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label.isEmpty ? '—' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _ImageFallback extends StatelessWidget {
  final ColorScheme colorScheme;
  const _ImageFallback({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: colorScheme.surfaceContainerHigh,
      alignment: Alignment.center,
      child: Icon(
        Icons.map_outlined,
        size: 36,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
      ),
    );
  }
}
