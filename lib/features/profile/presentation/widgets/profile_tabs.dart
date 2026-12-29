import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';

import 'package:helmove/features/profile/presentation/widgets/tabs/profile_about_tab.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/profile_posts_tab.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/profile_jots_tab.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/profile_reels_tab.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/profile_tagged_tab.dart';
import 'package:helmove/l10n/app_localizations.dart';

class ProfileTabBarSliver extends StatelessWidget {
  const ProfileTabBarSliver({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _ProfileTabBarDelegate(),
    );
  }
}

class _ProfileTabBarDelegate extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 60;
  @override
  double get maxExtent => 60;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final trackBg = isDark ? AppColors.darkSurface : const Color(0xFFF0F0F3);
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final activeFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final activeBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final activeText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final inactiveText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final tabs = <Tab>[
      Tab(
        iconMargin: const EdgeInsets.only(bottom: 2),
        icon: const Icon(Icons.info_outline_rounded, size: 17),
        text: l10n.about,
      ),
      Tab(
        iconMargin: const EdgeInsets.only(bottom: 2),
        icon: const Icon(Icons.edit_note_rounded, size: 19),
        text: l10n.jotsTab,
      ),
      Tab(
        iconMargin: const EdgeInsets.only(bottom: 2),
        icon: const Icon(Icons.grid_view_rounded, size: 17),
        text: l10n.postsTab,
      ),
      if (AppFeatureFlags.showReelsTab)
        Tab(
          iconMargin: const EdgeInsets.only(bottom: 2),
          icon: const Icon(Icons.video_collection_outlined, size: 17),
          text: l10n.reelsTab,
        ),
      if (AppFeatureFlags.showTaggedTab)
        Tab(
          iconMargin: const EdgeInsets.only(bottom: 2),
          icon: const Icon(Icons.assignment_ind_outlined, size: 17),
          text: l10n.taggedTab,
        ),
    ];

    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: trackBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: hairline, width: 1),
        ),
        child: TabBar(
          isScrollable: false,
          labelPadding: EdgeInsets.zero,
          onTap: (_) => HapticFeedback.selectionClick(),
          splashBorderRadius: BorderRadius.circular(999),
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          labelColor: activeText,
          unselectedLabelColor: inactiveText,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: activeFill,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: activeBorder, width: 1),
          ),
          labelStyle: AppTextStyles.medium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 10.5,
          ),
          unselectedLabelStyle: AppTextStyles.regular.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 10.5,
          ),
          tabs: tabs,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}

class ProfileTabViews extends StatefulWidget {
  final bool isOwnProfile;
  final int? viewedUserId;

  const ProfileTabViews({
    super.key,
    required this.isOwnProfile,
    required this.viewedUserId,
  });

  @override
  State<ProfileTabViews> createState() => _ProfileTabViewsState();
}

class _ProfileTabViewsState extends State<ProfileTabViews> {
  // Instagram Mantığı: Başlangıçta sadece ilk tab (About) yüklü.
  late final List<bool> _loadedTabs;
  late TabController _tabController;

  int get _tabCount {
    var count = 3;
    if (AppFeatureFlags.showReelsTab) count++;
    if (AppFeatureFlags.showTaggedTab) count++;
    return count;
  }

  @override
  void initState() {
    super.initState();
    _loadedTabs = List<bool>.filled(_tabCount, false);
    _loadedTabs[0] = true;
  }

  TabController? _attachedController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextController = DefaultTabController.of(context);
    if (_attachedController == nextController) return;
    _attachedController?.removeListener(_onTabChanged);
    _attachedController = nextController;
    _tabController = nextController;
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _attachedController?.removeListener(_onTabChanged);
    _attachedController = null;
    super.dispose();
  }

  void _onTabChanged() {
    if (!_loadedTabs[_tabController.index]) {
      setState(() {
        _loadedTabs[_tabController.index] = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabViews = <Widget>[
      ProfileAboutTab(
        isOwnProfile: widget.isOwnProfile,
        viewedUserId: widget.viewedUserId,
      ),
      _loadedTabs[1]
          ? ProfileJotsTab(
              isOwnProfile: widget.isOwnProfile,
              viewedUserId: widget.viewedUserId,
            )
          : const SizedBox.shrink(),
      _loadedTabs[2]
          ? ProfilePostsTab(
              isOwnProfile: widget.isOwnProfile,
              viewedUserId: widget.viewedUserId,
            )
          : const SizedBox.shrink(),
    ];

    var dynamicIndex = 3;
    if (AppFeatureFlags.showReelsTab) {
      tabViews.add(
        _loadedTabs[dynamicIndex] ? const ProfileReelsTab() : const SizedBox.shrink(),
      );
      dynamicIndex++;
    }

    if (AppFeatureFlags.showTaggedTab) {
      tabViews.add(
        _loadedTabs[dynamicIndex] ? const ProfileTaggedTab() : const SizedBox.shrink(),
      );
    }

    return TabBarView(
      children: tabViews,
    );
  }
}
