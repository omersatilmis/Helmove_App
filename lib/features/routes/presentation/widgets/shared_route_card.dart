import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [Rotalar] Apple / Swiss paylaşılan rota kartı:
/// hairline çerçeveli 24px kart → sahip + kısa tarih → 16px harita/foto kapağı
/// (+ cam puan rozeti) → kalın başlık + ince alt başlık → 3 kapsül bilgi pill'i
/// (başlangıç konumu, tahmini süre, uzunluk) → ince ayraç → beğeni / yorum /
/// paylaş / kaydet aksiyon satırı.
class SharedRouteCard extends StatelessWidget {
  final SharedRouteEntity route;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback? onSave;
  final bool isSaved;
  final bool isSaving;

  const SharedRouteCard({
    super.key,
    required this.route,
    required this.onTap,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    this.onSave,
    this.isSaved = false,
    this.isSaving = false,
  });

  static const double _coverHeight = 168;
  static final RegExp _rawCoordPattern = RegExp(
    r'^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightBackground;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final subtitleText = _resolveSubtitle(route);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOwnerHeader(context, cs, isDark, primaryText, secondaryText),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _buildCover(context, cs, isDark),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          route.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.35,
                            color: primaryText,
                          ),
                        ),
                        if (subtitleText.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Urbanist',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: secondaryText,
                            ),
                          ),
                        ],
                        const SizedBox(height: 11),
                        _buildMetaPills(isDark, secondaryText),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: borderColor,
                    ),
                  ),
                  _buildActionRow(context, isDark, secondaryText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// İnce alt başlık: varsa açıklama, yoksa başlangıç→bitiş etiketi.
  String _resolveSubtitle(SharedRouteEntity r) {
    final desc = r.description?.trim() ?? '';
    if (desc.isNotEmpty && !_rawCoordPattern.hasMatch(desc)) {
      return desc;
    }
    final label = r.routeLabel.trim();
    if (label.isNotEmpty && !_rawCoordPattern.hasMatch(label)) {
      return label;
    }
    return '';
  }

  /// Koordinat yerine başlangıç şehir/konum adını döndürür.
  String? _resolveStartLocation(SharedRouteEntity r) {
    final start = r.startCity?.trim() ?? '';
    if (start.isNotEmpty && !_rawCoordPattern.hasMatch(start)) {
      return start;
    }
    final end = r.endCity?.trim() ?? '';
    if (end.isNotEmpty && !_rawCoordPattern.hasMatch(end)) {
      return end;
    }
    return null;
  }

  String _formatDuration(SharedRouteEntity r) {
    final h = r.duration.inHours;
    final m = r.duration.inMinutes.remainder(60);
    if (h > 0) return '${h}s $m dk';
    return '$m dk';
  }

  String _formatDistance(SharedRouteEntity r) {
    return '${r.distanceKm.toStringAsFixed(1)} km';
  }

  Widget _buildOwnerHeader(
    BuildContext context,
    ColorScheme cs,
    bool isDark,
    Color primaryText,
    Color secondaryText,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Row(
        children: [
          _buildOwnerAvatar(isDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              route.owner.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
                color: primaryText,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatDate(context, route.createdAt),
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCover(
    BuildContext context,
    ColorScheme cs,
    bool isDark,
  ) {
    final photos = route.photos
        .where((p) => p.trim().isNotEmpty)
        .toList(growable: false);
    // Card margin 16*2 + inner cover inset 12*2 = 56
    final double coverWidth = (MediaQuery.sizeOf(context).width - 56.0)
        .clamp(120.0, 1200.0);
    final double dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);

    final Widget media;
    if (photos.isEmpty) {
      media = SizedBox(
        height: _coverHeight,
        width: double.infinity,
        child: _buildMapTile(cs, coverWidth, _coverHeight, dpr),
      );
    } else {
      final double mapWidth = (coverWidth - 3.0) * (2 / 3);
      final double photoWidth = (coverWidth - 3.0) * (1 / 3);
      media = SizedBox(
        height: _coverHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 2,
              child: _buildMapTile(cs, mapWidth, _coverHeight, dpr),
            ),
            const SizedBox(width: 3),
            Expanded(
              flex: 1,
              child: photos.length == 1
                  ? _buildPhotoTile(
                      cs,
                      photos.first,
                      width: photoWidth,
                      height: _coverHeight,
                      dpr: dpr,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _buildPhotoTile(
                            cs,
                            photos[0],
                            width: photoWidth,
                            height: (_coverHeight - 3.0) / 2,
                            dpr: dpr,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: _buildPhotoTile(
                            cs,
                            photos[1],
                            width: photoWidth,
                            height: (_coverHeight - 3.0) / 2,
                            dpr: dpr,
                            remainingCount: photos.length - 2,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      );
    }

    final hasRating = route.averageRating != null && route.ratingCount > 0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          media,
          if (hasRating)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.60),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFFFC857),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      route.averageRating!.toStringAsFixed(1),
                      style: const TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapTile(
    ColorScheme cs,
    double width,
    double height,
    double dpr,
  ) {
    final url = route.routeImageUrl;
    if (url == null || url.isEmpty) {
      return _buildCoverPlaceholder(cs);
    }

    final cacheW = (width * dpr).round().clamp(1, 1280);
    final cacheH = (height * dpr).round().clamp(1, 1280);

    final sized = url
        .toMapboxStaticSize(
          width: (width * 2).round().clamp(1, 1280),
          height: (height * 2).round().clamp(1, 1280),
        )
        .toAbsoluteImageUrl();

    return CachedNetworkImage(
      imageUrl: sized,
      fit: BoxFit.cover,
      memCacheWidth: cacheW,
      memCacheHeight: cacheH,
      placeholder: (_, _) => ColoredBox(color: cs.surfaceContainerHighest),
      errorWidget: (_, failedUrl, error) {
        debugPrint('[routeImage] yüklenemedi: $error\nurl: $failedUrl');
        return _buildCoverPlaceholder(cs);
      },
    );
  }

  Widget _buildPhotoTile(
    ColorScheme cs,
    String url, {
    required double width,
    required double height,
    required double dpr,
    int remainingCount = 0,
  }) {
    final image = CachedNetworkImage(
      imageUrl: url.toFeedThumbnail(),
      fit: BoxFit.cover,
      memCacheWidth: (width * dpr).round().clamp(1, 1080),
      memCacheHeight: (height * dpr).round().clamp(1, 1080),
      placeholder: (_, _) => ColoredBox(color: cs.surfaceContainerHighest),
      errorWidget: (_, _, _) => ColoredBox(
        color: cs.surfaceContainerHighest,
        child: Icon(
          Icons.broken_image_outlined,
          size: 20,
          color: cs.onSurfaceVariant.withValues(alpha: 0.4),
        ),
      ),
    );

    if (remainingCount <= 0) return image;

    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        ColoredBox(
          color: Colors.black.withValues(alpha: 0.48),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30),
                ),
              ),
              child: Text(
                '+$remainingCount',
                style: const TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoverPlaceholder(ColorScheme cs) {
    return ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.motorcycle_rounded,
          size: 42,
          color: cs.onSurfaceVariant.withValues(alpha: 0.38),
        ),
      ),
    );
  }

  Widget _buildMetaPills(bool isDark, Color secondaryText) {
    final pillBg = isDark
        ? AppColors.darkSurfaceContainer
        : const Color(0xFFF2F2F5);
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    Widget pill(IconData icon, String label) {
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
                  color: isDark
                      ? AppColors.darkTextPrimary.withValues(alpha: 0.85)
                      : AppColors.lightTextPrimary.withValues(alpha: 0.82),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final startLocation = _resolveStartLocation(route);

    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        if (startLocation != null)
          pill(Icons.location_on_outlined, startLocation),
        pill(Icons.timer_outlined, _formatDuration(route)),
        pill(Icons.add_road_rounded, _formatDistance(route)),
      ],
    );
  }

  Widget _buildActionRow(
    BuildContext context,
    bool isDark,
    Color secondaryText,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final isTr = Localizations.localeOf(context).languageCode == 'tr';
    final liked = route.likedByMe;
    const likedColor = Color(0xFFFF4D5A);
    final savedColor = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final commentText = route.commentCount > 0
        ? '${route.commentCount}'
        : (isTr ? 'Yorum Yap' : l10n.comment);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
      child: Row(
        children: [
          _ActionItem(
            icon: liked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: liked ? likedColor : secondaryText,
            label: route.likeCount > 0 ? '${route.likeCount}' : null,
            onTap: onLike,
          ),
          const SizedBox(width: 4),
          _ActionItem(
            icon: Icons.chat_bubble_outline_rounded,
            color: secondaryText,
            label: commentText,
            onTap: onComment,
          ),
          const Spacer(),
          _ActionItem(
            icon: Icons.share_outlined,
            color: secondaryText,
            onTap: onShare,
          ),
          if (onSave != null)
            _ActionItem(
              icon: isSaved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: isSaved ? savedColor : secondaryText,
              isLoading: isSaving,
              onTap: () {
                HapticFeedback.selectionClick();
                onSave!();
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOwnerAvatar(bool isDark) {
    final avatar = route.owner.avatarUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;
    final tint = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final textColor = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    final fallback = ColoredBox(
      color: tint,
      child: Center(
        child: Text(
          _initials(route.owner.displayName),
          style: TextStyle(
            fontFamily: 'Urbanist',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
      ),
    );

    return ClipOval(
      child: SizedBox(
        width: 32,
        height: 32,
        child: hasAvatar
            ? CachedNetworkImage(
                imageUrl: avatar.toAbsoluteImageUrl(),
                fit: BoxFit.cover,
                memCacheWidth: 96,
                memCacheHeight: 96,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }

  static String _initials(String name) {
    if (name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  static String _formatDate(BuildContext context, DateTime d) {
    final local = d.toLocal();
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).languageCode;
    final pattern = local.year == now.year ? 'd MMM' : 'd MMM y';
    return DateFormat(pattern, locale).format(local);
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String? label;
  final bool isLoading;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.color,
    this.label,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 1.8,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                )
              else
                Icon(icon, size: 19, color: color),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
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
