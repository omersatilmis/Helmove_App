import 'package:equatable/equatable.dart';
import '../../domain/entities/feed_scope.dart';
import '../../domain/entities/post_entity.dart';

enum PostsStatus { initial, loading, success, failure }

class PostsState extends Equatable {
  final PostsStatus status;
  final List<PostEntity> posts;
  final int? currentUserId;
  final bool hasReachedMax; // Keep for backward compatibility or UI checks
  final bool hasNextPage;
  final String? errorMessage;
  final int page;

  /// Aktif feed kapsamı (Global/Ülkem/Arkadaşlar/Gönderilerim).
  final FeedScope scope;

  const PostsState({
    this.status = PostsStatus.initial,
    this.posts = const [],
    this.currentUserId,
    this.hasReachedMax = false,
    this.hasNextPage = true,
    this.errorMessage,
    this.page = 1,
    this.scope = FeedScope.global,
  });

  PostsState copyWith({
    PostsStatus? status,
    List<PostEntity>? posts,
    int? currentUserId,
    bool? hasReachedMax,
    bool? hasNextPage,
    String? errorMessage,
    int? page,
    FeedScope? scope,
  }) {
    return PostsState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      currentUserId: currentUserId ?? this.currentUserId,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      errorMessage: errorMessage ?? this.errorMessage,
      page: page ?? this.page,
      scope: scope ?? this.scope,
    );
  }

  @override
  List<Object?> get props => [
    status,
    posts,
    currentUserId,
    hasReachedMax,
    hasNextPage,
    errorMessage,
    page,
    scope,
  ];
}
