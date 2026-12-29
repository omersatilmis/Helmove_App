import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/services/app_session.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/features/auth/domain/usecases/get_current_user_id_use_case.dart';
import 'package:helmove/features/content/posts/data/cache/post_feed_cache.dart';
import 'package:helmove/features/content/posts/domain/entities/post_entity.dart';
import 'package:helmove/features/content/posts/domain/usecases/delete_post_usecase.dart';
import 'package:helmove/features/content/posts/domain/usecases/get_feed_usecase.dart';
import 'package:helmove/features/content/posts/domain/usecases/get_user_posts_usecase.dart';
import 'package:helmove/features/content/posts/domain/usecases/like_post_usecase.dart';
import 'package:helmove/features/content/posts/presentation/bloc/posts_bloc.dart';
import 'package:helmove/features/content/posts/presentation/bloc/posts_event.dart';
import 'package:helmove/features/content/posts/presentation/bloc/posts_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

class ProfilePostsTab extends StatefulWidget {
  final bool isOwnProfile;
  final int? viewedUserId;

  const ProfilePostsTab({
    super.key,
    required this.isOwnProfile,
    required this.viewedUserId,
  });

  @override
  State<ProfilePostsTab> createState() => _ProfilePostsTabState();
}

class _ProfilePostsTabState extends State<ProfilePostsTab>
    with AutomaticKeepAliveClientMixin {
  late PostsBloc _postsBloc;
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _postsBloc = PostsBloc(
      getFeed: sl<GetPostsFeedUseCase>(),
      getUserPosts: sl<GetUserPostsUseCase>(),
      deletePost: sl<DeletePostUseCase>(),
      likePost: sl<LikePostUseCase>(),
      getCurrentUserIdUseCase: sl<GetCurrentUserIdUseCase>(),
      appSession: sl<AppSession>(),
      postFeedCache: sl<PostFeedCache>(),
    );
    _scrollController.addListener(_onScroll);
    _loadPosts(page: 1, isRefresh: true);
  }

  @override
  void didUpdateWidget(covariant ProfilePostsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewedUserId != widget.viewedUserId) {
      _loadPosts(page: 1, isRefresh: true);
    }
  }

  void _onScroll() {
    if (_isBottom) {
      final state = _postsBloc.state;
      if (state.hasNextPage &&
          !state.hasReachedMax &&
          state.status != PostsStatus.loading) {
        _loadPosts(page: state.page + 1);
      }
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    return currentScroll >= (maxScroll * 0.9);
  }

  void _loadPosts({int page = 1, bool isRefresh = false}) {
    final userId = widget.viewedUserId;
    if (userId == null) return;
    _postsBloc.add(
      GetUserPostsEvent(
        userId: userId,
        page: page,
        limit: 12,
        isRefresh: isRefresh,
      ),
    );
  }

  Future<void> _handleRefresh() async {
    if (widget.viewedUserId == null) return;
    _loadPosts(page: 1, isRefresh: true);
    try {
      await _postsBloc.stream
          .firstWhere((state) => state.status != PostsStatus.loading)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Zaman aşımı veya bloc kapanışı durumunda yenileme göstergesini kapat.
    }
  }

  String _resolveMediaUrl(PostEntity post) {
    final ownMedia = (post.thumbnailUrl?.isNotEmpty ?? false)
        ? post.thumbnailUrl
        : post.mediaUrl;
    if (ownMedia != null && ownMedia.isNotEmpty) {
      return ownMedia.toFeedThumbnail();
    }

    final rideImage =
        post.groupRide?.routeImageUrl ?? post.groupRide?.coverImageUrl;
    if (rideImage == null || rideImage.isEmpty) return '';
    return rideImage.contains('mapbox')
        ? rideImage.toMapboxStaticSize(width: 400, height: 400)
        : rideImage.toFeedThumbnail();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _postsBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final userId = widget.viewedUserId;

    final placeholderColor =
        isDark ? AppColors.darkSurface : const Color(0xFFF2F2F5);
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

    return BlocProvider.value(
      value: _postsBloc,
      child: RefreshIndicator.adaptive(
        onRefresh: _handleRefresh,
        color: softText,
        child: CustomScrollView(
          key: const PageStorageKey('posts_tab'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            ),
            BlocBuilder<PostsBloc, PostsState>(
              builder: (context, state) {
                if (userId == null ||
                    ((state.status == PostsStatus.initial ||
                            state.status == PostsStatus.loading) &&
                        state.posts.isEmpty)) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  );
                }

                if (state.status == PostsStatus.failure &&
                    state.posts.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 44,
                            color: isDark
                                ? AppColors.darkDangerSoftText
                                : AppColors.lightDangerSoftText,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.loadingProblem,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _loadPosts(page: 1, isRefresh: true);
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: softFill,
                              foregroundColor: softText,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              shape: StadiumBorder(
                                side: BorderSide(color: softBorder, width: 1),
                              ),
                            ),
                            child: Text(
                              l10n.tryAgainButton,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state.posts.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.grid_view_rounded,
                          size: 48,
                          color: secondaryText.withValues(alpha: 0.45),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.noPostsYetShort,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.only(top: 2),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 1.5,
                          crossAxisSpacing: 1.5,
                          childAspectRatio: 1.0,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final post = state.posts[index];
                      final mediaUrl = _resolveMediaUrl(post);
                      final hasMedia = mediaUrl.isNotEmpty;

                      return InkWell(
                        key: ValueKey(post.id),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          GoRouter.of(context).push(
                            '/profile/$userId/posts',
                            extra: {
                              'initialIndex': index,
                              'postsBloc': _postsBloc,
                            },
                          );
                        },
                        child: ColoredBox(
                          color: placeholderColor,
                          child: hasMedia
                              ? CachedNetworkImage(
                                  imageUrl: mediaUrl,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 400,
                                  memCacheHeight: 400,
                                  placeholder: (_, _) =>
                                      ColoredBox(color: placeholderColor),
                                  errorWidget: (_, _, _) => Icon(
                                    Icons.broken_image_outlined,
                                    color: secondaryText.withValues(alpha: 0.6),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (post.groupRide != null) ...[
                                        Icon(
                                          Icons.two_wheeler_rounded,
                                          size: 18,
                                          color: softText,
                                        ),
                                        const SizedBox(height: 4),
                                      ],
                                      Text(
                                        post.text.isNotEmpty
                                            ? post.text
                                            : (post.groupRide?.title ?? ''),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: primaryText.withValues(
                                            alpha: 0.85,
                                          ),
                                          fontSize: 11,
                                          height: 1.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      );
                    }, childCount: state.posts.length),
                  ),
                );
              },
            ),
            BlocBuilder<PostsBloc, PostsState>(
              builder: (context, state) {
                if (state.status == PostsStatus.loading &&
                    state.posts.isNotEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    ),
                  );
                }
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}
