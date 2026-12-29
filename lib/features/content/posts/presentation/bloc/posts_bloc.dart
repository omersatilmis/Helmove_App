import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/services/app_session.dart';
import '../../../../../core/services/post_like_sync_bus.dart';
import '../../../../auth/domain/usecases/get_current_user_id_use_case.dart';
import '../../domain/usecases/delete_post_usecase.dart';
import '../../domain/usecases/get_feed_usecase.dart';
import '../../domain/usecases/get_user_posts_usecase.dart';
import '../../domain/usecases/like_post_usecase.dart';
import '../../domain/entities/feed_scope.dart';
import '../../domain/entities/post_entity.dart';
import '../../data/cache/post_feed_cache.dart';
import 'posts_event.dart';
import 'posts_state.dart';

import '../../../../../core/models/paged_result.dart';

class PostsBloc extends Bloc<PostsEvent, PostsState> {
  static const int _cachePageSize = 10;

  final GetPostsFeedUseCase getFeed;
  final GetUserPostsUseCase getUserPosts;
  final DeletePostUseCase deletePost;
  final LikePostUseCase likePost;
  final GetCurrentUserIdUseCase getCurrentUserIdUseCase;
  final AppSession appSession;
  final PostFeedCache postFeedCache;
  StreamSubscription<int?>? _appSessionUserIdSubscription;
  StreamSubscription<PostLikeSyncPayload>? _postLikeSyncSubscription;
  final Set<int> _likeInFlightPostIds = <int>{};

  PostsBloc({
    required this.getFeed,
    required this.getUserPosts,
    required this.deletePost,
    required this.likePost,
    required this.getCurrentUserIdUseCase,
    required this.appSession,
    required this.postFeedCache,
  }) : super(const PostsState()) {
    on<GetFeedEvent>(_onGetFeed);
    on<ChangeFeedScopeEvent>(_onChangeFeedScope);
    on<GetUserPostsEvent>(_onGetUserPosts);
    on<DeletePostEvent>(_onDeletePost);
    on<LikePostEvent>(_onLikePost);
    on<SyncPostLikeStateEvent>(_onSyncPostLikeState);
    on<AdjustPostCommentCountEvent>(_onAdjustPostCommentCount);
    on<PostsCurrentUserChangedEvent>(_onPostsCurrentUserChanged);
    on<SeedInitialFeedEvent>(_onSeedInitialFeed);

    Future.microtask(_initializeCurrentUserBridge);

    _postLikeSyncSubscription = PostLikeSyncBus.instance.stream.listen((payload) {
      if (payload.origin == PostLikeSyncOrigin.posts || isClosed) {
        return;
      }

      add(
        SyncPostLikeStateEvent(
          postId: payload.postId,
          isLiked: payload.isLiked,
          likeCount: payload.likeCount,
        ),
      );
    });
  }

  Future<void> _initializeCurrentUserBridge() async {
    final userId = appSession.currentUserId ?? await getCurrentUserIdUseCase();
    if (!isClosed) {
      add(PostsCurrentUserChangedEvent(userId));
    }

    _appSessionUserIdSubscription = appSession.currentUserIdStream
        .distinct()
        .listen((userId) {
          if (!isClosed) {
            add(PostsCurrentUserChangedEvent(userId));
          }
        });
  }

  void _onPostsCurrentUserChanged(
    PostsCurrentUserChangedEvent event,
    Emitter<PostsState> emit,
  ) {
    if (state.currentUserId == event.userId) {
      return;
    }
    emit(state.copyWith(currentUserId: event.userId));
  }

  void _onSeedInitialFeed(
    SeedInitialFeedEvent event,
    Emitter<PostsState> emit,
  ) {
    if (event.posts.isEmpty) {
      return;
    }
    if (state.posts.isNotEmpty) {
      return;
    }

    emit(
      state.copyWith(
        status: PostsStatus.success,
        posts: event.posts,
        hasNextPage: event.hasNextPage,
        hasReachedMax: !event.hasNextPage,
        page: event.page,
      ),
    );
  }

  /// Kapsam değişimi: liste sıfırlanır, seçilen scope ile sayfa 1 çekilir.
  void _onChangeFeedScope(
    ChangeFeedScopeEvent event,
    Emitter<PostsState> emit,
  ) {
    if (state.scope == event.scope) return;
    emit(
      state.copyWith(
        scope: event.scope,
        posts: const [],
        page: 1,
        hasNextPage: true,
        hasReachedMax: false,
        status: PostsStatus.initial,
      ),
    );
    add(const GetFeedEvent(page: 1, limit: _cachePageSize, isRefresh: true));
  }

  Future<void> _onGetFeed(GetFeedEvent event, Emitter<PostsState> emit) async {
    try {
      // Prevent duplicate requests if already loading or reached max/has no more pages
      if (state.status == PostsStatus.loading) return;
      if (state.hasReachedMax && !event.isRefresh && event.page != 1) return;
      // Avoid showing loading state if we already have data (e.g. from bootstrap),
      // but STILL proceed with the network call to refresh the feed in the background.
      final hasInitialData = event.page == 1 && !event.isRefresh && state.posts.isNotEmpty;

      final scope = state.scope;
      // Disk cache + ETag yalnızca varsayılan (global) kapsam için tutulur;
      // diğer kapsamlar her zaman taze çekilir.
      final cacheEligible = scope == FeedScope.global;

      final currentUserId = state.currentUserId ?? appSession.currentUserId;
      final shouldLoadFromCache = cacheEligible &&
          event.page == 1 && !event.isRefresh && state.posts.isEmpty;
      var cacheApplied = false;
      PostFeedCacheSnapshot? firstPageSnapshot;

      if (cacheEligible && event.page == 1) {
        firstPageSnapshot = await postFeedCache.readFirstPage(
          userId: currentUserId,
          limit: event.limit,
        );
      }

      if (shouldLoadFromCache) {
        final cached = firstPageSnapshot;
        if (cached != null && cached.posts.isNotEmpty) {
          cacheApplied = true;
          emit(
            state.copyWith(
              status: PostsStatus.success,
              posts: cached.posts,
              hasNextPage: cached.hasNextPage,
              hasReachedMax: !cached.hasNextPage,
              page: 1,
            ),
          );
          // Cache applied, we emit the state so the user sees data instantly.
          // BUT, we DO NOT return here! We let the execution continue
          // to make silent network call for ETag validation/updates.
        }
      }

      if (!cacheApplied && !hasInitialData) {
        emit(
          state.copyWith(
            status: PostsStatus.loading,
            posts: state.posts, // Keep existing posts visible while refreshing
          ),
        );
      }

      final result = await getFeed(
        GetFeedParams(
          page: event.page,
          limit: event.limit,
          scope: scope,
          // On refresh, skip ETag so the server always returns fresh data (not 304)
          ifNoneMatch: (event.page == 1 && !event.isRefresh) ? firstPageSnapshot?.etag : null,
        ),
      );

      result.fold(
        (failure) {
          if (cacheApplied || hasInitialData) {
            emit(state.copyWith(status: PostsStatus.success));
            return;
          }
          emit(
            state.copyWith(
              status: PostsStatus.failure,
              errorMessage: failure.message,
            ),
          );
        },
        (fetchResult) {
          if (fetchResult.notModified) {
            final cached = firstPageSnapshot;
            if (cached != null) {
              emit(
                state.copyWith(
                  status: PostsStatus.success,
                  posts: cached.posts,
                  hasNextPage: cached.hasNextPage,
                  hasReachedMax: !cached.hasNextPage,
                  page: 1,
                ),
              );
            } else if (cacheApplied || hasInitialData) {
              emit(state.copyWith(status: PostsStatus.success));
            } else {
              emit(
                state.copyWith(
                  status: PostsStatus.failure,
                  errorMessage: 'Feed not modified but no cache is available.',
                ),
              );
            }
            return;
          }

          final pagedResult = fetchResult.data;
          if (pagedResult == null) {
            if (cacheApplied || hasInitialData) {
              emit(state.copyWith(status: PostsStatus.success));
              return;
            }
            emit(
              state.copyWith(
                status: PostsStatus.failure,
                errorMessage: 'Feed response is empty.',
              ),
            );
            return;
          }

          final List<PostEntity> allPosts = (event.isRefresh || event.page == 1)
              ? []
              : List<PostEntity>.from(state.posts);

          allPosts.addAll(pagedResult.items);

          emit(
            state.copyWith(
              status: PostsStatus.success,
              posts: allPosts,
              hasNextPage: pagedResult.metadata.hasNextPage,
              hasReachedMax:
                  pagedResult.items.length < event.limit ||
                  !pagedResult.metadata.hasNextPage,
              page: event.page,
            ),
          );

          if (cacheEligible && event.page == 1 && event.limit == _cachePageSize) {
            unawaited(
              postFeedCache.writeFirstPage(
                userId: currentUserId,
                posts: allPosts,
                hasNextPage: pagedResult.metadata.hasNextPage,
                etag: fetchResult.etag,
                limit: event.limit,
              ),
            );
          }
        },
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: PostsStatus.failure,
          errorMessage: "Unexpected error: $e",
        ),
      );
    }
  }

  Future<void> _onGetUserPosts(
    GetUserPostsEvent event,
    Emitter<PostsState> emit,
  ) async {
    try {
      if (state.status == PostsStatus.loading) return;
      if (!state.hasNextPage && !event.isRefresh && event.page != 1) return;

      emit(
        state.copyWith(
          status: PostsStatus.loading,
          posts: event.isRefresh ? [] : state.posts,
        ),
      );

      final result = await getUserPosts(
        GetUserPostsParams(
          userId: event.userId,
          page: event.page,
          limit: event.limit,
        ),
      );

      result.fold(
        (failure) => emit(
          state.copyWith(
            status: PostsStatus.failure,
            errorMessage: failure.message,
          ),
        ),
        (PagedResult<PostEntity> pagedResult) {
          final List<PostEntity> allPosts = event.isRefresh
              ? []
              : List<PostEntity>.from(state.posts);

          allPosts.addAll(pagedResult.items);

          emit(
            state.copyWith(
              status: PostsStatus.success,
              posts: allPosts,
              hasNextPage: pagedResult.metadata.hasNextPage,
              hasReachedMax:
                  pagedResult.items.length < event.limit ||
                  !pagedResult.metadata.hasNextPage,
              page: event.page,
            ),
          );
        },
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: PostsStatus.failure,
          errorMessage: "Unexpected error: $e",
        ),
      );
    }
  }

  Future<void> _onDeletePost(
    DeletePostEvent event,
    Emitter<PostsState> emit,
  ) async {
    final previousPosts = List.of(state.posts);
    try {
      // Optimistic Update: Remove locally first
      final updatedPosts = List.of(state.posts)
        ..removeWhere((p) => p.id == event.postId);

      emit(state.copyWith(posts: updatedPosts));
      _syncFirstPageCacheIfPossible(updatedPosts);

      final result = await deletePost(DeletePostParams(id: event.postId));

      result.fold(
        (failure) {
          // Revert if failed
          emit(
            state.copyWith(
              status: PostsStatus.failure,
              posts: previousPosts,
              errorMessage: failure.message,
            ),
          );
        },
        (_) {
          // Success - nothing to do as we already removed it
        },
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: PostsStatus.failure,
          posts: previousPosts,
          errorMessage: "Unexpected error: $e",
        ),
      );
    }
  }

  Future<void> _onLikePost(
    LikePostEvent event,
    Emitter<PostsState> emit,
  ) async {
    if (_likeInFlightPostIds.contains(event.postId)) return;
    _likeInFlightPostIds.add(event.postId);

    final originalPosts = List<PostEntity>.from(state.posts);

    try {
      final targetIndex = state.posts.indexWhere((post) => post.id == event.postId);
      final hasTargetInState = targetIndex >= 0;

      var optimisticIsLiked = false;
      var updatedPosts = List<PostEntity>.from(state.posts);

      if (hasTargetInState) {
        final targetPost = state.posts[targetIndex];
        optimisticIsLiked = !targetPost.isLiked;

        updatedPosts = state.posts.map((post) {
          if (post.id != event.postId) {
            return post;
          }

          final nextLikeCount = optimisticIsLiked
              ? post.likeCount + 1
              : (post.likeCount > 0 ? post.likeCount - 1 : 0);

          return post.copyWith(
            isLiked: optimisticIsLiked,
            likeCount: nextLikeCount,
          );
        }).toList();

        emit(state.copyWith(posts: updatedPosts));
        _syncFirstPageCacheIfPossible(updatedPosts);
        final syncedPost = updatedPosts[targetIndex];
        PostLikeSyncBus.instance.emit(
          PostLikeSyncPayload(
            postId: event.postId,
            isLiked: syncedPost.isLiked,
            likeCount: syncedPost.likeCount,
            origin: PostLikeSyncOrigin.posts,
          ),
        );
      } else if (event.currentIsLiked != null) {
        optimisticIsLiked = !event.currentIsLiked!;
      } else {
        return;
      }

      final result = await likePost(
        LikePostParams(postId: event.postId, isLiked: optimisticIsLiked),
      );

      result.fold(
        (failure) {
          if (!hasTargetInState) {
            return;
          }

          emit(
            state.copyWith(
              posts: originalPosts,
              errorMessage: failure.message,
            ),
          );

          final originalPost = originalPosts.firstWhere(
            (post) => post.id == event.postId,
            orElse: () => updatedPosts[targetIndex],
          );
          PostLikeSyncBus.instance.emit(
            PostLikeSyncPayload(
              postId: event.postId,
              isLiked: originalPost.isLiked,
              likeCount: originalPost.likeCount,
              origin: PostLikeSyncOrigin.posts,
            ),
          );
        },
        (_) => null,
      );
    } catch (e) {
      emit(
        state.copyWith(
          posts: originalPosts,
          errorMessage: "Unexpected error: $e",
        ),
      );
    } finally {
      _likeInFlightPostIds.remove(event.postId);
    }
  }

  void _onSyncPostLikeState(
    SyncPostLikeStateEvent event,
    Emitter<PostsState> emit,
  ) {
    var changed = false;
    final updatedPosts = state.posts.map((post) {
      if (post.id != event.postId) {
        return post;
      }

      changed = true;
      return post.copyWith(
        isLiked: event.isLiked,
        likeCount: event.likeCount,
      );
    }).toList();

    if (!changed) {
      return;
    }

    emit(state.copyWith(posts: updatedPosts));
    _syncFirstPageCacheIfPossible(updatedPosts);
  }

  void _onAdjustPostCommentCount(
    AdjustPostCommentCountEvent event,
    Emitter<PostsState> emit,
  ) {
    if (event.delta == 0) {
      return;
    }

    var changed = false;
    final updatedPosts = state.posts.map((post) {
      if (post.id != event.postId) {
        return post;
      }

      changed = true;
      final nextCount = post.commentCount + event.delta;
      return post.copyWith(commentCount: nextCount < 0 ? 0 : nextCount);
    }).toList();

    if (!changed) {
      return;
    }

    emit(state.copyWith(posts: updatedPosts));
    _syncFirstPageCacheIfPossible(updatedPosts);
  }
  void _syncFirstPageCacheIfPossible(List<PostEntity> posts) {
    if (state.scope != FeedScope.global || state.page != 1 || posts.isEmpty) {
      return;
    }

    final currentUserId = state.currentUserId ?? appSession.currentUserId;
    unawaited(_writeFirstPageCache(currentUserId: currentUserId, posts: posts));
  }

  Future<void> _writeFirstPageCache({
    required int? currentUserId,
    required List<PostEntity> posts,
  }) async {
    final existingCache = await postFeedCache.readFirstPage(
      userId: currentUserId,
      limit: _cachePageSize,
    );
    await postFeedCache.writeFirstPage(
      userId: currentUserId,
      posts: posts,
      hasNextPage: state.hasNextPage,
      etag: existingCache?.etag,
      limit: _cachePageSize,
    );
  }

  @override
  Future<void> close() {
    _appSessionUserIdSubscription?.cancel();
    _postLikeSyncSubscription?.cancel();
    return super.close();
  }
}


