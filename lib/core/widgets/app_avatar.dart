import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/profile/presentation/providers/profile_provider.dart';
import '../utils/image_url_extensions.dart';

class AppAvatar extends StatelessWidget {
  final double radius;
  final String? overrideImageUrl;
  final int? userId;
  final bool isCurrentUser;

  const AppAvatar({
    super.key,
    this.radius = 20.0,
    this.overrideImageUrl,
    this.userId,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isCurrentUser) {
      return _buildCurrentUserAvatar(context);
    }

    final authProvider = context.read<AuthProvider>();
    if (userId != null && userId == authProvider.currentUser?.id) {
      return _buildCurrentUserAvatar(context);
    }

    return _buildAvatar(context, overrideImageUrl);
  }

  Widget _buildCurrentUserAvatar(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();

    final profileImageUrl =
        profileProvider.profileImageUrl ??
        authProvider.currentUser?.profileImageUrl;

    return _buildAvatar(context, profileImageUrl);
  }

  Widget _buildAvatar(BuildContext context, String? imageUrl) {
    final cs = Theme.of(context).colorScheme;
    final diameter = radius * 2;
    final cacheSize = (diameter * 3).round().clamp(48, 360);
    final absoluteUrl = imageUrl?.toAbsoluteImageUrl();
    final hasImage = absoluteUrl != null && absoluteUrl.isNotEmpty;

    final fallback = ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.person_rounded,
          size: radius * 1.1,
          color: cs.onSurfaceVariant,
        ),
      ),
    );

    return ClipOval(
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: hasImage
            ? CachedNetworkImage(
                imageUrl: absoluteUrl.toAvatarThumbnail(),
                fit: BoxFit.cover,
                memCacheWidth: cacheSize,
                memCacheHeight: cacheSize,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
