import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';

/// Kart menüsü öğesi (sağ üst ⋮).
class MyRouteCardMenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const MyRouteCardMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });
}

/// [Rotalarım] Ortak kart — Rotalar feed'indeki SharedRouteCard'ın görsel dili
/// (radius 18, kapak görseli + motosiklet placeholder, h3 başlık, route info
/// satırı) ama sosyal öğeler (owner header, beğeni/yorum) olmadan.
/// Geçmiş sürüş ve planlanan rota kartlarının ikisi de bunu kullanır.
class MyRouteCard extends StatelessWidget {
  final String? imageUrl;
  final String title;

  /// "12 Tem 2026 · 142 km · 2s 15dk" gibi tek satır bilgi.
  final String infoLine;
  final VoidCallback? onTap;
  final List<MyRouteCardMenuItem> menuItems;

  /// Alt sağdaki ana aksiyon (Geçmiş: "Paylaş", Planlanan: "Haritada Aç").
  final Widget? actionButton;

  /// Kapak üstünde rozet (ör. "Paylaşıldı").
  final String? badge;

  const MyRouteCard({
    super.key,
    this.imageUrl,
    required this.title,
    required this.infoLine,
    this.onTap,
    this.menuItems = const [],
    this.actionButton,
    this.badge,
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
            _buildCover(colorScheme),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.h3.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.route_outlined,
                              size: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                infoLine,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (actionButton != null) ...[
                    const SizedBox(width: 8),
                    actionButton!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCover(ColorScheme colorScheme) {
    final url = imageUrl;
    final cover = (url == null || url.isEmpty)
        ? Container(
            height: 130,
            width: double.infinity,
            color: colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.motorcycle_rounded,
              size: 44,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
          )
        : CachedNetworkImage(
            imageUrl: url.toAbsoluteImageUrl(),
            height: 130,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(
              height: 130,
              color: colorScheme.surfaceContainerHighest,
            ),
            errorWidget: (_, failedUrl, error) {
              debugPrint('[routeImage] yüklenemedi: $error\nurl: $failedUrl');
              return Container(
                height: 130,
                color: colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.motorcycle_rounded,
                  size: 44,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                ),
              );
            },
          );

    return Stack(
      children: [
        cover,
        if (badge != null)
          Positioned(
            left: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (menuItems.isNotEmpty)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
              child: PopupMenuButton<int>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                onSelected: (i) => menuItems[i].onTap(),
                itemBuilder: (context) => [
                  for (var i = 0; i < menuItems.length; i++)
                    PopupMenuItem(
                      value: i,
                      child: Row(
                        children: [
                          Icon(
                            menuItems[i].icon,
                            size: 20,
                            color: menuItems[i].destructive
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            menuItems[i].label,
                            style: menuItems[i].destructive
                                ? TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
