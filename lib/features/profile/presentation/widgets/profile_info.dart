import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/features/profile/presentation/pages/edit_profile.dart';
import 'package:helmove/features/friendship/domain/entities/friendship_status.dart';
import 'package:helmove/features/friendship/presentation/bloc/status/friendship_status_state.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/widgets/add_content_bottom_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileInfo extends StatelessWidget {
  final String firstName;
  final String lastName;
  final String username;
  final String? bio;
  final String? profileImageUrl;
  final String? coverImageUrl;

  // 🔥 YENİ: Bu profil oturum açan kişiye mi ait?
  final bool isOwnProfile;

  // 🔥 YENİ: İstatistik verileri ve callback'ler
  final String? friendCount;
  final String? followerCount;
  final String? followingCount;
  final String? ratingPoints;
  final VoidCallback? onFriendsTap;
  final VoidCallback? onRatingTap;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onFollowingTap;
  final VoidCallback? onMessageTap;

  // 🔥 YENİ: Takip durumu ve callback'ler
  final bool isFollowing;
  final bool isFollower;
  final bool isFollowActionLoading;
  final UserTier tier;
  final VoidCallback? onFollowTap;
  final VoidCallback? onUnfollowTap;


  final String? city;
  final String? region;
  final String? instagramUrl;
  final String? youtubeUrl;
  final String? twitterUrl;

  // 🔥 FRIENDSHIP ACTIONS
  final FriendshipStatus? friendshipStatus;
  final FriendRequestType? friendRequestType;
  final bool isLoadingStatus;
  final VoidCallback? onSendRequest;
  final VoidCallback? onCancelRequest;
  final VoidCallback? onAcceptRequest;
  final VoidCallback? onRejectRequest;
  final VoidCallback? onRemoveFriend;

  const ProfileInfo({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.bio,
    this.profileImageUrl,
    this.coverImageUrl,
    this.isOwnProfile = false,
    this.friendCount,
    this.followerCount,
    this.followingCount,
    this.ratingPoints,
    this.onFriendsTap,
    this.onRatingTap,
    this.onFollowersTap,
    this.onFollowingTap,
    this.onMessageTap,
    this.friendshipStatus,
    this.friendRequestType,
    this.isLoadingStatus = false,
    this.onSendRequest,
    this.onCancelRequest,
    this.onAcceptRequest,
    this.onRejectRequest,
    this.onRemoveFriend,
    this.isFollowing = false,
    this.isFollower = false,
    this.isFollowActionLoading = false,
    this.tier = UserTier.free,
    this.onFollowTap,
    this.onUnfollowTap,
    this.city,
    this.region,
    this.instagramUrl,
    this.youtubeUrl,
    this.twitterUrl,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        children: [
          _ProfileHeaderSection(profileImageUrl: profileImageUrl, coverImageUrl: coverImageUrl),

          _NameSection(
            firstName: firstName,
            lastName: lastName,
            username: username,
            tier: tier,
          ),

          if (bio != null && bio!.isNotEmpty) _BioSection(bio: bio!),

          if ((city != null && city!.isNotEmpty) || (region != null && region!.isNotEmpty))
            _LocationSection(city: city, region: region),

          _StatsSection(
            friendCount: friendCount ?? "0",
            followerCount: followerCount ?? "0",
            followingCount: followingCount ?? "0",
            ratingPoints: ratingPoints ?? "0",
            onFriendsTap: onFriendsTap,
            onRatingTap: onRatingTap,
            onFollowersTap: onFollowersTap,
            onFollowingTap: onFollowingTap,
          ),

          if ((instagramUrl != null && instagramUrl!.isNotEmpty) ||
              (youtubeUrl != null && youtubeUrl!.isNotEmpty) ||
              (twitterUrl != null && twitterUrl!.isNotEmpty))
            _SocialLinksSection(
              instagramUrl: instagramUrl,
              youtubeUrl: youtubeUrl,
              twitterUrl: twitterUrl,
            ),

          // 🔥 Durumu alt widget'a iletiyoruz
          _ActionButtonsSection(
            isOwnProfile: isOwnProfile,
            onMessageTap: onMessageTap,
            friendshipStatus: friendshipStatus,
            friendRequestType: friendRequestType,
            isLoadingStatus: isLoadingStatus,
            onSendRequest: onSendRequest,
            onCancelRequest: onCancelRequest,
            onAcceptRequest: onAcceptRequest,
            onRejectRequest: onRejectRequest,
            onRemoveFriend: onRemoveFriend,
            isFollowing: isFollowing,
            isFollower: isFollower,
            isFollowActionLoading: isFollowActionLoading,
            onFollowTap: onFollowTap,
            onUnfollowTap: onUnfollowTap,
          ),
        ],
      ),
    );
  }
}

class _ProfileHeaderSection extends StatelessWidget {
  final String? profileImageUrl;
  final String? coverImageUrl;

  const _ProfileHeaderSection({this.profileImageUrl, this.coverImageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1.8,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: ShaderMask(
              shaderCallback: (rect) {
                return const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black, Colors.transparent],
                  stops: [0.65, 1],
                ).createShader(rect);
              },
              blendMode: BlendMode.dstIn,
              child: (coverImageUrl != null && coverImageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: coverImageUrl!.toAbsoluteImageUrl(),
                      fit: BoxFit.cover,
                      memCacheWidth: 1080,
                      errorWidget: (ctx, url, err) => Image.asset(
                        'assets/images/background_placeholder.png',
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      'assets/images/background_placeholder.png',
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          Positioned(
            bottom: -25,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.brightness == Brightness.dark
                        ? AppColors.darkPrimarySoftBorder
                        : AppColors.lightPrimarySoftBorder,
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child: SizedBox(
                    width: 98,
                    height: 98,
                    child: () {
                      final url = profileImageUrl?.toAbsoluteImageUrl();
                      final fallback = ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.person_rounded,
                          size: 46,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      );
                      if (url != null && url.isNotEmpty) {
                        return CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          memCacheWidth: 312,
                          memCacheHeight: 312,
                          placeholder: (_, _) => fallback,
                          errorWidget: (_, _, _) => fallback,
                        );
                      }
                      return fallback;
                    }(),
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

// Bio Section Widget
class _BioSection extends StatelessWidget {
  final String bio;

  const _BioSection({required this.bio});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Text(
        bio,
        textAlign: TextAlign.center,
        style: AppTextStyles.medium.copyWith(
          fontSize: 14,
          color: theme.colorScheme.onSurface.withValues(alpha:0.7),
        ),
      ),
    );
  }
}

class _LocationSection extends StatelessWidget {
  final String? city;
  final String? region;

  const _LocationSection({this.city, this.region});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final parts = [
      if (city != null && city!.isNotEmpty) city!,
      if (region != null && region!.isNotEmpty) region!,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkNeutralSoftFill
                : AppColors.lightNeutralSoftFill,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isDark
                  ? AppColors.darkNeutralSoftBorder
                  : AppColors.lightNeutralSoftBorder,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_rounded,
                size: 13,
                color: isDark
                    ? AppColors.darkPrimarySoftText
                    : AppColors.lightPrimarySoftText,
              ),
              const SizedBox(width: 4),
              Text(
                parts.join(', '),
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialLinksSection extends StatelessWidget {
  final String? instagramUrl;
  final String? youtubeUrl;
  final String? twitterUrl;

  const _SocialLinksSection({this.instagramUrl, this.youtubeUrl, this.twitterUrl});

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (instagramUrl != null && instagramUrl!.isNotEmpty)
            _SocialIcon(
              icon: 'assets/icons/ic_instagram.png',
              fallbackIcon: Icons.camera_alt_outlined,
              color: const Color(0xFFE1306C),
              onTap: () => _open('https://instagram.com/$instagramUrl'),
            ),
          if (youtubeUrl != null && youtubeUrl!.isNotEmpty) ...[
            if (instagramUrl != null && instagramUrl!.isNotEmpty) const SizedBox(width: 16),
            _SocialIcon(
              icon: 'assets/icons/ic_youtube.png',
              fallbackIcon: Icons.play_circle_outline,
              color: const Color(0xFFFF0000),
              onTap: () => _open('https://youtube.com/@$youtubeUrl'),
            ),
          ],
          if (twitterUrl != null && twitterUrl!.isNotEmpty) ...[
            if ((instagramUrl != null && instagramUrl!.isNotEmpty) ||
                (youtubeUrl != null && youtubeUrl!.isNotEmpty))
              const SizedBox(width: 16),
            _SocialIcon(
              icon: 'assets/icons/ic_twitter.png',
              fallbackIcon: Icons.alternate_email,
              color: const Color(0xFF1DA1F2),
              onTap: () => _open('https://x.com/$twitterUrl'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final String icon;
  final IconData fallbackIcon;
  final Color color;
  final VoidCallback onTap;

  const _SocialIcon({required this.icon, required this.fallbackIcon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(fallbackIcon, color: color, size: 18),
      ),
    );
  }
}

class _NameSection extends StatelessWidget {
  final String firstName;
  final String lastName;
  final String username;
  final UserTier tier;

  const _NameSection({
    required this.firstName,
    required this.lastName,
    required this.username,
    this.tier = UserTier.free,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        const SizedBox(height: 30),

        // 1. İsim Soyisim Birleşimi
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "$firstName $lastName",
              style: AppTextStyles.h2.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (tier != UserTier.free) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.verified_rounded,
                color: tier == UserTier.plus ? AppColors.primary : Colors.amber,
                size: 22,
              ),
            ],
          ],
        ),

        const SizedBox(height: 2),

        // 2. Kullanıcı Adı (@ işareti ile)
        Text(
          "@$username", // 👈 Dinamik Veri
          style: AppTextStyles.medium.copyWith(
            fontSize: 14,
            color: theme.colorScheme.onSurface.withValues(alpha:0.6),
          ),
        ),

        const SizedBox(height: 10),
      ],
    );
  }
}

class _StatsSection extends StatelessWidget {
  final String friendCount;
  final String followerCount;
  final String followingCount;
  final String ratingPoints;
  final VoidCallback? onFriendsTap;
  final VoidCallback? onRatingTap;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onFollowingTap;

  const _StatsSection({
    required this.friendCount,
    required this.followerCount,
    required this.followingCount,
    required this.ratingPoints,
    this.onFriendsTap,
    this.onRatingTap,
    this.onFollowersTap,
    this.onFollowingTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final l10n = AppLocalizations.of(context)!;

    final items = <Widget>[
      if (AppFeatureFlags.showRatingsSection)
        Expanded(
          child: _StatItem(ratingPoints, l10n.rating, onTap: onRatingTap),
        ),
      Expanded(
        child: _StatItem(friendCount, l10n.friends, onTap: onFriendsTap),
      ),
      Expanded(
        child: _StatItem(followerCount, l10n.followers, onTap: onFollowersTap),
      ),
      Expanded(
        child: _StatItem(followingCount, l10n.following, onTap: onFollowingTap),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              items[i],
              if (i < items.length - 1)
                Container(
                  width: 1,
                  height: 28,
                  color: hairline,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String count;
  final String label;
  final VoidCallback? onTap;

  const _StatItem(this.count, this.label, {this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count,
              style: AppTextStyles.h3.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _ActionButtonsSection extends StatelessWidget {
  final bool isOwnProfile;
  final bool isLoadingStatus;
  final VoidCallback? onMessageTap;
  final FriendshipStatus? friendshipStatus;
  final FriendRequestType? friendRequestType;
  final VoidCallback? onSendRequest;
  final VoidCallback? onCancelRequest;
  final VoidCallback? onAcceptRequest;
  final VoidCallback? onRejectRequest;
  final VoidCallback? onRemoveFriend;

  // 🔥 YENİ
  final bool isFollowing;
  final bool isFollower;
  final bool isFollowActionLoading;
  final VoidCallback? onFollowTap;
  final VoidCallback? onUnfollowTap;

  const _ActionButtonsSection({
    required this.isOwnProfile,
    this.isLoadingStatus = false,
    this.onMessageTap,
    this.friendshipStatus,
    this.friendRequestType,
    this.onSendRequest,
    this.onCancelRequest,
    this.onAcceptRequest,
    this.onRejectRequest,
    this.onRemoveFriend,
    this.isFollowing = false,
    this.isFollower = false,
    this.isFollowActionLoading = false,
    this.onFollowTap,
    this.onUnfollowTap,
  });

  @override
  Widget build(BuildContext context) {
    final buttons = Row(
      children: isOwnProfile
          ? _buildOwnProfileButtons(context)
          : _buildOtherProfileButtons(context),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 1),
      child: isOwnProfile ||
              !isFollower ||
              !AppFeatureFlags.showProfileFollowInfo
          ? buttons
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Seni takip ediyor",
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                buttons,
              ],
            ),
    );
  }

  List<Widget> _buildOwnProfileButtons(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final primaryBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final primaryText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    final neutralFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final neutralText = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    return [
      Expanded(
        child: TextButton.icon(
          onPressed: () {
            HapticFeedback.selectionClick();
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const EditProfilePage()));
          },
          icon: const Icon(Icons.edit_rounded, size: 18),
          label: Text(
            AppLocalizations.of(context)!.edit,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          style: TextButton.styleFrom(
            backgroundColor: primaryFill,
            foregroundColor: primaryText,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: StadiumBorder(
              side: BorderSide(color: primaryBorder, width: 1),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: TextButton.icon(
          onPressed: () {
            HapticFeedback.selectionClick();
            AddContentBottomSheet.show(context);
          },
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(
            AppLocalizations.of(context)!.addContent,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          style: TextButton.styleFrom(
            backgroundColor: neutralFill,
            foregroundColor: neutralText,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: StadiumBorder(
              side: BorderSide(color: neutralBorder, width: 1),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildOtherProfileButtons(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final primaryBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final primaryText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    final neutralFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final neutralText = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerBorder = isDark
        ? AppColors.darkDangerSoftBorder
        : AppColors.lightDangerSoftBorder;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;

    if (isLoadingStatus) {
      return [
        Expanded(
          child: TextButton(
            onPressed: null,
            style: TextButton.styleFrom(
              backgroundColor: neutralFill,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: StadiumBorder(
                side: BorderSide(color: neutralBorder, width: 1),
              ),
            ),
            child: const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            ),
          ),
        ),
        const SizedBox(width: 10),
        const SizedBox(width: 44),
      ];
    }

    Widget mainActionBtn;
    final status = friendshipStatus ?? FriendshipStatus.none;

    if (status == FriendshipStatus.accepted) {
      mainActionBtn = TextButton.icon(
        onPressed: () {
          HapticFeedback.selectionClick();
          _showRemoveFriendAction(context);
        },
        icon: const Icon(Icons.person_rounded, size: 17),
        label: Text(
          AppLocalizations.of(context)!.youAreFriends,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
        ),
        style: TextButton.styleFrom(
          backgroundColor: neutralFill,
          foregroundColor: neutralText,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          shape: StadiumBorder(
            side: BorderSide(color: neutralBorder, width: 1),
          ),
        ),
      );
    } else if (status == FriendshipStatus.pending) {
      if (friendRequestType == FriendRequestType.received) {
        return [
          Expanded(
            child: TextButton.icon(
              onPressed: onAcceptRequest,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(
                AppLocalizations.of(context)!.confirm,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: primaryFill,
                foregroundColor: primaryText,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: StadiumBorder(
                  side: BorderSide(color: primaryBorder, width: 1),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextButton.icon(
              onPressed: onRejectRequest,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(
                AppLocalizations.of(context)!.reject,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: dangerFill,
                foregroundColor: dangerText,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: StadiumBorder(
                  side: BorderSide(color: dangerBorder, width: 1),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _buildMessageIconButton(isDark),
        ];
      } else {
        mainActionBtn = TextButton.icon(
          onPressed: onCancelRequest,
          icon: const Icon(Icons.schedule_rounded, size: 17),
          label: Text(
            AppLocalizations.of(context)!.sentStatus,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
          ),
          style: TextButton.styleFrom(
            backgroundColor: neutralFill,
            foregroundColor: neutralText,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
            shape: StadiumBorder(
              side: BorderSide(color: neutralBorder, width: 1),
            ),
          ),
        );
      }
    } else {
      mainActionBtn = TextButton.icon(
        onPressed: onSendRequest,
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
        label: Text(
          AppLocalizations.of(context)!.addFriend,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        style: TextButton.styleFrom(
          backgroundColor: primaryFill,
          foregroundColor: primaryText,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          shape: StadiumBorder(
            side: BorderSide(color: primaryBorder, width: 1),
          ),
        ),
      );
    }

    final followBtn = isFollowing
        ? TextButton(
            onPressed: isFollowActionLoading ? null : onUnfollowTap,
            style: TextButton.styleFrom(
              backgroundColor: neutralFill,
              foregroundColor: neutralText,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: StadiumBorder(
                side: BorderSide(color: neutralBorder, width: 1),
              ),
            ),
            child: isFollowActionLoading
                ? const SizedBox(
                    height: 15,
                    width: 15,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : Text(
                    AppLocalizations.of(context)!.followingStatus,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
          )
        : TextButton(
            onPressed: isFollowActionLoading ? null : onFollowTap,
            style: TextButton.styleFrom(
              backgroundColor: primaryFill,
              foregroundColor: primaryText,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: StadiumBorder(
                side: BorderSide(color: primaryBorder, width: 1),
              ),
            ),
            child: isFollowActionLoading
                ? const SizedBox(
                    height: 15,
                    width: 15,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : Text(
                    AppLocalizations.of(context)!.follow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
          );

    return [
      Expanded(flex: 3, child: mainActionBtn),
      const SizedBox(width: 8),
      Expanded(flex: 3, child: followBtn),
      const SizedBox(width: 8),
      _buildMessageIconButton(isDark),
    ];
  }

  Widget _buildMessageIconButton(bool isDark) {
    final fill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final border = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final fg = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    return Material(
      color: fill,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onMessageTap?.call();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 1),
          ),
          child: Icon(Icons.chat_bubble_outline_rounded, color: fg, size: 19),
        ),
      ),
    );
  }

  void _showRemoveFriendAction(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      if (onRemoveFriend != null) onRemoveFriend!();
                    },
                    icon: const Icon(Icons.person_remove_rounded, size: 20),
                    label: Text(
                      AppLocalizations.of(context)!.removeFriend,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.darkDangerSoftFill
                          : AppColors.lightDangerSoftFill,
                      foregroundColor: isDark
                          ? AppColors.darkDangerSoftText
                          : AppColors.lightDangerSoftText,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: isDark
                              ? AppColors.darkDangerSoftBorder
                              : AppColors.lightDangerSoftBorder,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
