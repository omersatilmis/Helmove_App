import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/text_styles.dart';
import '../../data/api/post_api.dart';
import '../../domain/entities/feed_scope.dart';
import '../bloc/posts_bloc.dart';
import '../bloc/posts_event.dart';
import '../bloc/posts_state.dart';
import '../widgets/post_card.dart';
import '../../../../interaction/presentation/widgets/comments_sheet.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/features/content/posts/presentation/feed_scope_l10n.dart';

class FeedView extends StatefulWidget {
  const FeedView({super.key});

  @override
  State<FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends State<FeedView> {
  static const int _feedPageSize = 10;

  /// Ülke, oturum başına bir kez sessizce backend'e bildirilir ("Ülkem"
  /// filtresi User.Country ile çalışır). Başarısızlık kullanıcıya yansımaz.
  static bool _countrySyncAttempted = false;

  final ScrollController _scrollController = ScrollController();
  late final PostsBloc _postsBloc;

  @override
  void initState() {
    super.initState();
    _postsBloc = sl<PostsBloc>();
    _postsBloc.add(const GetFeedEvent(page: 1, limit: _feedPageSize));
    _scrollController.addListener(_onScroll);
    _syncCountryOncePerSession();
  }

  void _syncCountryOncePerSession() {
    if (_countrySyncAttempted) return;
    _countrySyncAttempted = true;
    final country = PlatformDispatcher.instance.locale.countryCode;
    if (country == null || country.length != 2) return;
    unawaited(
      sl<PostApi>().updateMyCountry(country).catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      final state = _postsBloc.state;
      if (state.status != PostsStatus.loading && state.hasNextPage) {
        _postsBloc.add(
          GetFeedEvent(page: state.page + 1, limit: _feedPageSize),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PostsBloc, PostsState>(
      bloc: _postsBloc,
      builder: (context, state) {
        return Column(
          children: [
            _buildScopeChips(context, state.scope),
            Expanded(child: _buildBody(context, state)),
          ],
        );
      },
    );
  }

  /// Kapsam filtresi: Global / Ülkem / Arkadaşlar / Gönderilerim.
  Widget _buildScopeChips(BuildContext context, FeedScope selected) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        itemCount: FeedScope.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final scope = FeedScope.values[index];
          final isSelected = scope == selected;
          return Material(
            color: isSelected
                ? colorScheme.primary.withValues(alpha: 0.12)
                : colorScheme.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _postsBloc.add(ChangeFeedScopeEvent(scope)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? colorScheme.primary.withValues(alpha: 0.6)
                        : colorScheme.onSurface.withValues(alpha: 0.1),
                  ),
                ),
                child: Text(
                  scope.label(AppLocalizations.of(context)!),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, PostsState state) {
    if (state.status == PostsStatus.loading && state.posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

        if (state.status == PostsStatus.failure && state.posts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error),
                const SizedBox(height: 16),
                Text(
                  errorTextOr(state.errorMessage, AppLocalizations.of(context)!.unknownError),
                  style: AppTextStyles.medium,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    _postsBloc.add(
                      const GetFeedEvent(
                        isRefresh: true,
                        page: 1,
                        limit: _feedPageSize,
                      ),
                    );
                  },
                  child: Text(AppLocalizations.of(context)!.retry),
                ),
              ],
            ),
          );
        }

        if (state.posts.isEmpty) {
          return Center(
            child: Text(
              AppLocalizations.of(context)!.noPostsYet,
              style: AppTextStyles.medium.copyWith(
                color: AppColors.darkTextSecondary,
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            _postsBloc.add(
              const GetFeedEvent(
                isRefresh: true,
                page: 1,
                limit: _feedPageSize,
              ),
            );
          },
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: state.hasReachedMax
                ? state.posts.length
                : state.posts.length + 1,
            itemBuilder: (context, index) {
              if (index >= state.posts.length) {
                return const _BottomLoader();
              }

              final post = state.posts[index];
              final isLast =
                  state.hasReachedMax && index == state.posts.length - 1;

              return Padding(
                padding: isLast
                    ? const EdgeInsets.only(bottom: 80)
                    : EdgeInsets.zero,
                child: PostCardModern(
                  post: post,
                  currentUserId: state.currentUserId,
                  onDelete: () {
                    _postsBloc.add(DeletePostEvent(post.id));
                  },
                  onLike: () {
                    _postsBloc.add(
                      LikePostEvent(post.id, currentIsLiked: post.isLiked),
                    );
                  },
                  onComment: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      useRootNavigator: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => CommentsSheet(
                        contentId: post.id,
                        onCommentCountDelta: (delta) {
                          _postsBloc.add(
                            AdjustPostCommentCountEvent(
                              postId: post.id,
                              delta: delta,
                            ),
                          );
                        },
                      ),
                    );
                  },
                  onShare: () {},
                  onSave: () {},
                  onReport: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context)!.reportReceived,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
  }
}

class _BottomLoader extends StatelessWidget {
  const _BottomLoader();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
