import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/friendship_error_mapper.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../friendship/domain/entities/friend_user_entity.dart';
import '../bloc/discover_bloc.dart';
import '../bloc/discover_event.dart';
import '../bloc/discover_state.dart';

class DiscoverSearchPage extends StatefulWidget {
  const DiscoverSearchPage({super.key});

  @override
  State<DiscoverSearchPage> createState() => _DiscoverSearchPageState();
}

class _DiscoverSearchPageState extends State<DiscoverSearchPage> {
  late final TextEditingController _searchController;
  late final FocusNode _focusNode;
  final ValueNotifier<bool> _hasText = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _focusNode = FocusNode();
    _searchController.addListener(_onTextChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _onTextChanged() {
    final notEmpty = _searchController.text.isNotEmpty;
    if (_hasText.value != notEmpty) _hasText.value = notEmpty;
  }

  @override
  void dispose() {
    _searchController.removeListener(_onTextChanged);
    _searchController.dispose();
    _focusNode.dispose();
    _hasText.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    final trimmedQuery = query.trim().toLowerCase();
    if (trimmedQuery.isNotEmpty) {
      context.read<DiscoverBloc>().add(SearchUsersEvent(query: trimmedQuery));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final surfaceBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        // Klavye açılırken üstteki belirteç/içerik yukarı kaymasın — sabit kalsın.
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Apple / Swiss kapsül arama satırı
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Row(
                  children: [
                    AppFrostedButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      size: 40,
                      iconSize: 19,
                      onTap: () => context.pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: surfaceBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: hairline, width: 1),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: secondaryText,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                focusNode: _focusNode,
                                textInputAction: TextInputAction.search,
                                onSubmitted: _performSearch,
                                cursorColor: softText,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontSize: 15,
                                  color: primaryText,
                                ),
                                decoration: InputDecoration(
                                  hintText: l10n.searchUserHint,
                                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                                    fontSize: 14.5,
                                    color: secondaryText.withValues(alpha: 0.7),
                                  ),
                                  filled: false,
                                  isCollapsed: true,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                ),
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable: _hasText,
                              builder: (context, hasText, _) {
                                if (!hasText) return const SizedBox.shrink();
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    _searchController.clear();
                                    context.read<DiscoverBloc>().add(
                                      const ClearSearchEvent(),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: Icon(
                                      Icons.cancel_rounded,
                                      size: 18,
                                      color: secondaryText.withValues(
                                        alpha: 0.75,
                                      ),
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
                child: BlocBuilder<DiscoverBloc, DiscoverState>(
                  builder: (context, state) {
                    if (state is DiscoverLoading) {
                      return const Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: EdgeInsets.only(top: 56),
                          child: CircularProgressIndicator.adaptive(),
                        ),
                      );
                    }

                    if (state is DiscoverMinQueryLength) {
                      return Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 48, 24, 0),
                          child: _FixedHintCard(
                            surfaceBg: surfaceBg,
                            hairline: hairline,
                            iconBg: softFill,
                            iconBorder: softBorder,
                            iconColor: softText,
                            icon: Icons.text_fields_rounded,
                            title: l10n.enter_min_characters(state.minLength),
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                      );
                    }

                    if (state is DiscoverFailure) {
                      final mappedMessage = FriendshipErrorMapper.mapForUi(
                        rawMessage: state.message,
                        l10n: l10n,
                        fallback: l10n.errorOccurred,
                      );

                      return Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 48, 24, 0),
                          child: _FixedHintCard(
                            surfaceBg: surfaceBg,
                            hairline: hairline,
                            iconBg: isDark
                                ? AppColors.darkDangerSoftFill
                                : AppColors.lightDangerSoftFill,
                            iconBorder: isDark
                                ? AppColors.darkDangerSoftBorder
                                : AppColors.lightDangerSoftBorder,
                            iconColor: isDark
                                ? AppColors.darkDangerSoftText
                                : AppColors.lightDangerSoftText,
                            icon: Icons.error_outline_rounded,
                            title: mappedMessage,
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                      );
                    }

                    if (state is DiscoverLoaded) {
                      final results = state.results;
                      if (results.isEmpty) {
                        return Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 48, 24, 0),
                            child: _FixedHintCard(
                              surfaceBg: surfaceBg,
                              hairline: hairline,
                              iconBg: isDark
                                  ? AppColors.darkNeutralSoftFill
                                  : AppColors.lightNeutralSoftFill,
                              iconBorder: isDark
                                  ? AppColors.darkNeutralSoftBorder
                                  : AppColors.lightNeutralSoftBorder,
                              iconColor: secondaryText,
                              icon: Icons.search_off_rounded,
                              title: l10n.userNotFound,
                              primaryText: primaryText,
                              secondaryText: secondaryText,
                            ),
                          ),
                        );
                      }

                      final kbInset = MediaQuery.viewInsetsOf(context).bottom;
                      final navInset = MediaQuery.paddingOf(context).bottom;

                      return ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          (kbInset > 0 ? kbInset : navInset) + 28,
                        ),
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: surfaceBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: hairline, width: 1),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (var i = 0; i < results.length; i++) ...[
                                  _UserSearchTile(
                                    key: ValueKey(results[i].id),
                                    user: results[i],
                                    isDark: isDark,
                                  ),
                                  if (i < results.length - 1)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      indent: 74,
                                      endIndent: 16,
                                      color: hairline,
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    }

                    // Başlangıç durumu — üstte sabit durur, klavye açılınca kaymaz.
                    return Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 48, 24, 0),
                        child: _FixedHintCard(
                          surfaceBg: surfaceBg,
                          hairline: hairline,
                          iconBg: softFill,
                          iconBorder: softBorder,
                          iconColor: softText,
                          icon: Icons.person_search_rounded,
                          title: l10n.searchFriends,
                          subtitle: l10n.searchByUsernameOrName,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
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
    );
  }
}

class _FixedHintCard extends StatelessWidget {
  final Color surfaceBg;
  final Color hairline;
  final Color iconBg;
  final Color iconBorder;
  final Color iconColor;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color primaryText;
  final Color secondaryText;

  const _FixedHintCard({
    required this.surfaceBg,
    required this.hairline,
    required this.iconBg,
    required this.iconBorder,
    required this.iconColor,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
              border: Border.all(color: iconBorder, width: 1),
            ),
            child: Icon(icon, size: 28, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.medium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: primaryText,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 13.5,
                height: 1.4,
                color: secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserSearchTile extends StatelessWidget {
  final FriendUserEntity user;
  final bool isDark;

  const _UserSearchTile({super.key, required this.user, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;

    final profilePictureUrl = user.profilePictureUrl;
    final hasAvatar =
        profilePictureUrl != null && profilePictureUrl.isNotEmpty;
    final displayName = user.fullName.isNotEmpty
        ? user.fullName
        : user.username;
    final avatarFallback = ColoredBox(
      color: isDark ? AppColors.darkSurfaceContainer : const Color(0xFFEAEAEF),
      child: Icon(Icons.person_rounded, color: secondaryText, size: 22),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          context.push('/profile/${user.id}');
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: softBorder.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: ClipOval(
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: hasAvatar
                        ? CachedNetworkImage(
                            imageUrl: profilePictureUrl.toAbsoluteImageUrl(),
                            fit: BoxFit.cover,
                            memCacheWidth: 132,
                            memCacheHeight: 132,
                            placeholder: (_, _) => avatarFallback,
                            errorWidget: (_, _, _) => avatarFallback,
                          )
                        : avatarFallback,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.medium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      "@${user.username}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 12.5,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: secondaryText.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
