import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';

/// [Rotalar] Paylaşılan rota kartı — sosyal post yapısı:
/// owner header → rota görseli → başlık + rota/km/süre → beğeni/yorum/paylaş.
class SharedRouteCard extends StatelessWidget {
  final SharedRouteEntity route;

  /// nearby modunda başlangıç şehri satırında mesafe vurgusu yapılabilir.
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  const SharedRouteCard({
    super.key,
    required this.route,
    required this.onTap,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOwnerHeader(colorScheme),
            _buildCover(colorScheme),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    route.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h3.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildRouteInfoLine(colorScheme),
                ],
              ),
            ),
            _buildActionRow(colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildOwnerHeader(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Row(
        children: [
          _buildOwnerAvatar(colorScheme),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              route.owner.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            _formatDate(route.createdAt),
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  static const double _coverHeight = 150;

  /// Kapak: rota fotoğrafı yoksa tam genişlik harita; varsa harita solda
  /// (baskın), fotoğraflar sağda dikey şeritte. İkiden fazla fotoğrafta
  /// ikincinin üstünde "+N" rozeti çıkar.
  Widget _buildCover(ColorScheme colorScheme) {
    final photos = route.photos.where((p) => p.trim().isNotEmpty).toList();

    if (photos.isEmpty) {
      return SizedBox(
        height: _coverHeight,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) => _buildMapTile(
            colorScheme,
            constraints.maxWidth,
            _coverHeight,
          ),
        ),
      );
    }

    return SizedBox(
      height: _coverHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: LayoutBuilder(
              builder: (context, constraints) => _buildMapTile(
                colorScheme,
                constraints.maxWidth,
                _coverHeight,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            flex: 1,
            child: photos.length == 1
                ? _buildPhotoTile(colorScheme, photos.first)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildPhotoTile(colorScheme, photos[0]),
                      ),
                      const SizedBox(height: 2),
                      Expanded(
                        child: _buildPhotoTile(
                          colorScheme,
                          photos[1],
                          // 3. ve sonrası için sayaç rozeti.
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

  /// Rota haritası. Mapbox static görseli hedef çerçeve oranında istenir —
  /// aksi halde geniş (600x240) görsel dar kutuya `cover` ile basılınca
  /// kenarlarından kırpılıp aşırı yakınlaşmış görünür.
  Widget _buildMapTile(
    ColorScheme colorScheme,
    double width,
    double height,
  ) {
    final url = route.routeImageUrl;
    if (url == null || url.isEmpty) {
      return _buildCoverPlaceholder(colorScheme);
    }

    // Retina için 2x iste; toMapboxStaticSize 1280 üst sınırını uygular.
    final sized = url
        .toMapboxStaticSize(
          width: (width * 2).round().clamp(1, 1280),
          height: (height * 2).round().clamp(1, 1280),
        )
        .toAbsoluteImageUrl();

    return CachedNetworkImage(
      imageUrl: sized,
      fit: BoxFit.cover,
      placeholder: (_, _) =>
          ColoredBox(color: colorScheme.surfaceContainerHighest),
      errorWidget: (_, failedUrl, error) {
        debugPrint('[routeImage] yüklenemedi: $error\nurl: $failedUrl');
        return _buildCoverPlaceholder(colorScheme);
      },
    );
  }

  Widget _buildPhotoTile(
    ColorScheme colorScheme,
    String url, {
    int remainingCount = 0,
  }) {
    final image = CachedNetworkImage(
      imageUrl: url.toFeedThumbnail(),
      fit: BoxFit.cover,
      placeholder: (_, _) =>
          ColoredBox(color: colorScheme.surfaceContainerHighest),
      errorWidget: (_, _, _) => ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.broken_image_outlined,
          size: 20,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
        ),
      ),
    );

    if (remainingCount <= 0) return image;

    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        ColoredBox(
          color: Colors.black.withValues(alpha: 0.45),
          child: Center(
            child: Text(
              '+$remainingCount',
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoverPlaceholder(ColorScheme colorScheme) {
    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.motorcycle_rounded,
        size: 44,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
      ),
    );
  }

  Widget _buildRouteInfoLine(ColorScheme colorScheme) {
    final label = route.routeLabel;
    final parts = [
      if (label.isNotEmpty) label,
      route.distanceFormatted,
      route.durationFormatted,
    ];
    return Row(
      children: [
        Icon(Icons.route_outlined, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            parts.join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
      child: Row(
        children: [
          _ActionButton(
            icon: route.likedByMe
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: route.likedByMe ? Colors.redAccent : colorScheme.onSurfaceVariant,
            label: route.likeCount > 0 ? '${route.likeCount}' : null,
            onTap: onLike,
          ),
          _ActionButton(
            icon: Icons.mode_comment_outlined,
            color: colorScheme.onSurfaceVariant,
            label: route.commentCount > 0 ? '${route.commentCount}' : null,
            onTap: onComment,
          ),
          _ActionButton(
            icon: Icons.share_outlined,
            color: colorScheme.onSurfaceVariant,
            onTap: onShare,
          ),
          const Spacer(),
          if (route.averageRating != null && route.ratingCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded,
                      size: 16, color: Colors.amber),
                  const SizedBox(width: 3),
                  Text(
                    route.averageRating!.toStringAsFixed(1),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOwnerAvatar(ColorScheme colorScheme) {
    final avatar = route.owner.avatarUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;
    return CircleAvatar(
      radius: 14,
      backgroundColor: colorScheme.primary.withValues(alpha: 0.15),
      backgroundImage: hasAvatar
          ? CachedNetworkImageProvider(avatar.toAbsoluteImageUrl())
          : null,
      child: hasAvatar
          ? null
          : Text(
              _initials(route.owner.displayName),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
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

  static const _months = [
    'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
    'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
  ];

  static String _formatDate(DateTime d) {
    final local = d.toLocal();
    final now = DateTime.now();
    if (local.year == now.year) {
      return '${local.day} ${_months[local.month - 1]}';
    }
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String? label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(
                label!,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
