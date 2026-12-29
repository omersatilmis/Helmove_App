import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/domain/usecases/get_current_user_id_use_case.dart';
import '../../features/content/jots/data/api/jots_api.dart';
import '../../features/content/jots/data/cache/jot_feed_cache.dart';
import '../../features/content/jots/data/datasources/jots_remote_datasource.dart';
import '../../features/content/jots/data/repositories/jots_repository_impl.dart';
import '../../features/content/jots/domain/repositories/jots_repository.dart';
import '../../features/content/jots/domain/usecases/create_jot_usecase.dart';
import '../../features/content/jots/domain/usecases/delete_jot_usecase.dart';
import '../../features/content/jots/domain/usecases/get_feed_usecase.dart';
import '../../features/content/jots/domain/usecases/get_user_jots_usecase.dart';
import '../../features/content/jots/domain/usecases/like_jot_usecase.dart';
import '../../features/content/jots/presentation/bloc/jots_bloc.dart';
import '../../features/content/posts/data/api/post_api.dart';
import '../../features/content/posts/data/cache/post_feed_cache.dart';
import '../../features/content/posts/data/datasources/post_remote_datasource.dart';
import '../../features/content/posts/data/repositories/post_repository_impl.dart';
import '../../features/content/posts/domain/repositories/post_repository.dart';
import '../../features/content/posts/domain/usecases/create_post_usecase.dart';
import '../../features/content/posts/domain/usecases/delete_post_usecase.dart';
import '../../features/content/posts/domain/usecases/get_feed_usecase.dart';
import '../../features/content/posts/domain/usecases/get_user_posts_usecase.dart';
import '../../features/content/posts/domain/usecases/like_post_usecase.dart';
import '../../features/content/posts/presentation/bloc/create_post_cubit.dart';
import '../../features/content/posts/presentation/bloc/posts_bloc.dart';
import '../../features/discover/data/api/discover_api.dart';
import '../../features/discover/data/datasources/discover_remote_datasource.dart';
import '../../features/discover/data/repositories/discover_repository_impl.dart';
import '../../features/discover/domain/repositories/discover_repository.dart';
import '../../features/discover/domain/usecases/get_explore_usecase.dart';
import '../../features/discover/domain/usecases/search_users_usecase.dart';
import '../../features/discover/presentation/bloc/discover_bloc.dart';
import '../../features/follow/data/data_sources/follow_remote_data_source.dart';
import '../../features/follow/data/repositories/follow_repository_impl.dart';
import '../../features/follow/domain/repositories/follow_repository.dart';
import '../../features/follow/domain/usecases/follow_block_user_usecase.dart';
import '../../features/follow/domain/usecases/follow_unblock_user_usecase.dart';
import '../../features/follow/domain/usecases/follow_user_usecase.dart';
import '../../features/follow/domain/usecases/get_blocked_users_usecase.dart';
import '../../features/follow/domain/usecases/get_followers_usecase.dart';
import '../../features/follow/domain/usecases/get_following_usecase.dart';
import '../../features/follow/domain/usecases/unfollow_user_usecase.dart';
import '../../features/follow/presentation/bloc/action/follow_action_bloc.dart';
import '../../features/follow/presentation/bloc/list/follow_list_bloc.dart';
import '../../features/friendship/data/api/friendship_api.dart';
import '../../features/friendship/data/datasources/friendship_remote_datasource.dart';
import '../../features/friendship/data/repositories/friendship_repository_impl.dart';
import '../../features/friendship/domain/repositories/friendship_repository.dart';
import '../../features/friendship/domain/usecases/accept_friend_request_usecase.dart';
import '../../features/friendship/domain/usecases/block_user_usecase.dart';
import '../../features/friendship/domain/usecases/cancel_sent_request_usecase.dart';
import '../../features/friendship/domain/usecases/get_friends_usecase.dart';
import '../../features/friendship/domain/usecases/get_friendship_stats_usecase.dart';
import '../../features/friendship/domain/usecases/get_friendship_status_usecase.dart';
import '../../features/friendship/domain/usecases/get_mutual_friends_usecase.dart';
import '../../features/friendship/domain/usecases/get_my_friends_usecase.dart';
import '../../features/friendship/domain/usecases/get_pending_requests_usecase.dart';
import '../../features/friendship/domain/usecases/get_sent_requests_usecase.dart';
import '../../features/friendship/domain/usecases/reject_friend_request_usecase.dart';
import '../../features/friendship/domain/usecases/remove_friend_usecase.dart';
import '../../features/friendship/domain/usecases/search_friends_usecase.dart';
import '../../features/friendship/domain/usecases/send_friend_request_usecase.dart';
import '../../features/friendship/domain/usecases/unblock_user_usecase.dart';
import '../../features/friendship/presentation/bloc/action/friendship_action_bloc.dart';
import '../../features/friendship/presentation/bloc/list/friendship_list_bloc.dart';
import '../../features/friendship/presentation/bloc/status/friendship_status_bloc.dart';
import '../../features/interaction/data/datasources/comment_remote_datasource.dart';
import '../../features/interaction/data/repositories/comment_repository_impl.dart';
import '../../features/interaction/domain/repositories/comment_repository.dart';
import '../../features/interaction/domain/usecases/add_comment_usecase.dart';
import '../../features/interaction/domain/usecases/delete_comment_usecase.dart';
import '../../features/interaction/domain/usecases/get_comments_usecase.dart';
import '../../features/interaction/presentation/bloc/comments_bloc.dart';
import '../../features/media/data/api/media_api.dart';
import '../../features/media/data/repositories/media_repository_impl.dart';
import '../../features/media/domain/repositories/media_repository.dart';
import '../../features/media/domain/usecases/upload_image_usecase.dart';
import '../../features/messages/data/datasources/message_remote_data_source.dart';
import '../../features/messages/data/repositories/message_repository_impl.dart';
import '../../features/messages/domain/repositories/message_repository.dart';
import '../../features/messages/domain/usecases/clear_conversation_usecase.dart';
import '../../features/messages/domain/usecases/delete_conversation_usecase.dart';
import '../../features/messages/domain/usecases/delete_message_usecase.dart';
import '../../features/messages/domain/usecases/edit_message_usecase.dart';
import '../../features/messages/domain/usecases/get_conversation_messages_usecase.dart';
import '../../features/messages/domain/usecases/get_conversations_usecase.dart';
import '../../features/messages/domain/usecases/get_unread_count_usecase.dart'
    as msg_unread;
import '../../features/messages/domain/usecases/mark_conversation_as_read_usecase.dart';
import '../../features/messages/domain/usecases/send_message_usecase.dart';
import '../../features/messages/presentation/bloc/chat/chat_bloc.dart';
import '../../features/messages/presentation/bloc/conversations/conversations_bloc.dart';
import '../../features/notification/data/datasources/notification_remote_data_source.dart';
import '../../features/notification/data/repositories/notification_repository_impl.dart';
import '../../features/notification/domain/repositories/notification_repository.dart';
import '../../features/notification/domain/usecases/delete_notification_group_usecase.dart';
import '../../features/notification/domain/usecases/delete_notification_usecase.dart';
import '../../features/notification/domain/usecases/get_grouped_notifications_usecase.dart';
import '../../features/notification/domain/usecases/get_notifications_usecase.dart';
import '../../features/notification/domain/usecases/get_unread_count_usecase.dart'
    as notif_unread;
import '../../features/notification/domain/usecases/mark_all_notifications_read_usecase.dart';
import '../../features/notification/domain/usecases/mark_group_read_usecase.dart';
import '../../features/notification/domain/usecases/mark_notification_read_usecase.dart';
import '../../features/notification/presentation/bloc/notifications_bloc.dart';
import '../services/app_session.dart';
import 'di_helpers.dart';

/// Core social dependencies needed on startup (home feed + unread badges).
void registerSocialCoreDi(GetIt sl) {
  // Messages core path (startup unread badge fallback)
  registerLazyIfAbsent<MessageRemoteDataSource>(
    sl,
    () => MessageRemoteDataSourceImpl(sl()),
  );
  registerLazyIfAbsent<MessageRepository>(
    sl,
    () => MessageRepositoryImpl(sl()),
  );
  registerLazyIfAbsent(sl, () => msg_unread.GetUnreadCountUseCase(sl()));

  // Posts (home feed)
  registerLazyIfAbsent(sl, () => PostFeedCache(sl<SharedPreferences>()));
  registerLazyIfAbsent(sl, () => PostApi(sl()));
  registerLazyIfAbsent<PostRemoteDataSource>(
    sl,
    () => PostRemoteDataSourceImpl(sl<PostApi>()),
  );
  registerLazyIfAbsent<PostRepository>(
    sl,
    () => PostRepositoryImpl(sl<PostRemoteDataSource>()),
  );
  registerFactoryIfAbsent(sl, () => GetPostsFeedUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetUserPostsUseCase(sl()));
  registerFactoryIfAbsent(sl, () => DeletePostUseCase(sl()));
  registerFactoryIfAbsent(sl, () => LikePostUseCase(sl()));
  registerLazyIfAbsent(
    sl,
    () => PostsBloc(
      getFeed: sl<GetPostsFeedUseCase>(),
      getUserPosts: sl<GetUserPostsUseCase>(),
      deletePost: sl<DeletePostUseCase>(),
      likePost: sl<LikePostUseCase>(),
      getCurrentUserIdUseCase: sl<GetCurrentUserIdUseCase>(),
      appSession: sl<AppSession>(),
      postFeedCache: sl<PostFeedCache>(),
    ),
  );

  // Notification unread count fallback for home top bar
  registerLazyIfAbsent<NotificationRemoteDataSource>(
    sl,
    () => NotificationRemoteDataSourceImpl(client: sl()),
  );
  registerLazyIfAbsent<NotificationRepository>(
    sl,
    () => NotificationRepositoryImpl(remoteDataSource: sl()),
  );
  registerLazyIfAbsent(sl, () => notif_unread.GetUnreadCountUseCase(sl()));
}

/// Deferred social features: Friendship, Follow, Discover, Jots, Media,
/// Comments, Notifications, Messages blocs and Post creation.
void registerSocialDeferredDi(GetIt sl) {
  // Friendship
  registerLazyIfAbsent(sl, () => FriendshipApi(sl()));
  registerLazyIfAbsent<FriendshipRemoteDataSource>(
    sl,
    () => FriendshipRemoteDataSourceImpl(sl()),
  );
  registerLazyIfAbsent<FriendshipRepository>(
    sl,
    () => FriendshipRepositoryImpl(sl()),
  );
  registerLazyIfAbsent(sl, () => GetMyFriendsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetFriendsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetPendingRequestsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetSentRequestsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetFriendshipStatsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetMutualFriendsUseCase(sl()));
  registerLazyIfAbsent(sl, () => SearchFriendsUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => FriendshipListBloc(
      getMyFriends: sl(),
      getFriends: sl(),
      getPendingRequests: sl(),
      getSentRequests: sl(),
      getStats: sl(),
      getMutualFriends: sl(),
      searchFriends: sl(),
    ),
  );
  registerLazyIfAbsent(sl, () => SendFriendRequestUseCase(sl()));
  registerLazyIfAbsent(sl, () => AcceptFriendRequestUseCase(sl()));
  registerLazyIfAbsent(sl, () => RejectFriendRequestUseCase(sl()));
  registerLazyIfAbsent(sl, () => CancelSentRequestUseCase(sl()));
  registerLazyIfAbsent(sl, () => RemoveFriendUseCase(sl()));
  registerLazyIfAbsent(sl, () => BlockUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => UnblockUserUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => FriendshipActionBloc(
      sendFriendRequest: sl(),
      acceptFriendRequest: sl(),
      rejectFriendRequest: sl(),
      cancelSentRequest: sl(),
      removeFriend: sl(),
      blockUser: sl(),
      unblockUser: sl(),
    ),
  );
  registerLazyIfAbsent(sl, () => GetFriendshipStatusUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => FriendshipStatusBloc(
      getFriendshipStatus: sl(),
      getPendingRequests: sl(),
      getSentRequests: sl(),
    ),
  );

  // Follow
  registerLazyIfAbsent<FollowRemoteDataSource>(
    sl,
    () => FollowRemoteDataSourceImpl(dio: sl()),
  );
  registerLazyIfAbsent<FollowRepository>(
    sl,
    () => FollowRepositoryImpl(remoteDataSource: sl()),
  );
  registerLazyIfAbsent(sl, () => FollowUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => UnfollowUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => FollowBlockUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => FollowUnblockUserUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetFollowersUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetFollowingUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetBlockedUsersUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => FollowActionBloc(
      followUserUseCase: sl(),
      unfollowUserUseCase: sl(),
      blockUserUseCase: sl(),
      unblockUserUseCase: sl(),
    ),
  );
  registerFactoryIfAbsent(
    sl,
    () => FollowersListBloc(getFollowersUseCase: sl()),
  );
  registerFactoryIfAbsent(
    sl,
    () => FollowingListBloc(getFollowingUseCase: sl()),
  );
  registerFactoryIfAbsent(
    sl,
    () => BlockedListBloc(getBlockedUsersUseCase: sl()),
  );

  // Discover (single registration — duplicate copy removed)
  registerLazyIfAbsent(sl, () => DiscoverApi(sl()));
  registerLazyIfAbsent<DiscoverRemoteDataSource>(
    sl,
    () => DiscoverRemoteDataSourceImpl(sl()),
  );
  registerLazyIfAbsent<DiscoverRepository>(
    sl,
    () => DiscoverRepositoryImpl(sl()),
  );
  registerFactoryIfAbsent(sl, () => SearchUsersUseCase(sl()));
  registerFactoryIfAbsent(sl, () => GetExploreUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => DiscoverBloc(
      searchUsers: sl<SearchUsersUseCase>(),
      getExplore: sl<GetExploreUseCase>(),
      likePost: sl<LikePostUseCase>(),
    ),
  );

  // Jots
  registerLazyIfAbsent(sl, () => JotsApi(sl()));
  registerLazyIfAbsent<JotsRemoteDataSource>(
    sl,
    () => JotsRemoteDataSourceImpl(sl()),
  );
  registerLazyIfAbsent<JotsRepository>(sl, () => JotsRepositoryImpl(sl()));
  registerLazyIfAbsent(sl, () => CreateJotUseCase(sl()));
  registerLazyIfAbsent(sl, () => DeleteJotUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetUserJotsUseCase(sl()));
  registerLazyIfAbsent(sl, () => LikeJotUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetJotsFeedUseCase(sl()));
  registerLazyIfAbsent(sl, () => JotFeedCache(sl<SharedPreferences>()));
  registerFactoryIfAbsent(
    sl,
    () => JotsBloc(
      getUserJots: sl<GetUserJotsUseCase>(),
      getFeed: sl<GetJotsFeedUseCase>(),
      createJot: sl<CreateJotUseCase>(),
      deleteJot: sl<DeleteJotUseCase>(),
      likeJot: sl<LikeJotUseCase>(),
      jotFeedCache: sl<JotFeedCache>(),
      uploadImage: sl<UploadImageUseCase>(),
      appSession: sl<AppSession>(),
      getCurrentUserIdUseCase: sl<GetCurrentUserIdUseCase>(),
    ),
  );

  // Media
  registerLazyIfAbsent(sl, () => MediaApi(sl()));
  registerLazyIfAbsent<MediaRepository>(sl, () => MediaRepositoryImpl(sl()));
  registerLazyIfAbsent(sl, () => UploadImageUseCase(sl()));

  // Post creation
  registerLazyIfAbsent(sl, () => CreatePostUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => CreatePostCubit(createPost: sl(), uploadImage: sl()),
  );

  // Interaction (Comments)
  registerLazyIfAbsent<CommentRemoteDataSource>(
    sl,
    () => CommentRemoteDataSourceImpl(sl()),
  );
  registerLazyIfAbsent<CommentRepository>(
    sl,
    () => CommentRepositoryImpl(sl<CommentRemoteDataSource>()),
  );
  registerLazyIfAbsent(sl, () => GetCommentsUseCase(sl()));
  registerLazyIfAbsent(sl, () => AddCommentUseCase(sl()));
  registerLazyIfAbsent(sl, () => DeleteCommentUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => CommentsBloc(
      getComments: sl(),
      addComment: sl(),
      deleteComment: sl(),
      getCurrentUserIdUseCase: sl<GetCurrentUserIdUseCase>(),
      appSession: sl<AppSession>(),
    ),
  );

  // Notifications
  registerLazyIfAbsent(sl, () => GetNotificationsUseCase(sl()));
  registerLazyIfAbsent(sl, () => GetGroupedNotificationsUseCase(sl()));
  registerLazyIfAbsent(sl, () => MarkNotificationReadUseCase(sl()));
  registerLazyIfAbsent(sl, () => MarkAllNotificationsReadUseCase(sl()));
  registerLazyIfAbsent(sl, () => MarkGroupReadUseCase(sl()));
  registerLazyIfAbsent(sl, () => DeleteNotificationUseCase(sl()));
  registerLazyIfAbsent(sl, () => DeleteNotificationGroupUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => NotificationsBloc(
      getNotifications: sl(),
      getGroupedNotifications: sl(),
      getUnreadCount: sl(),
      markNotificationRead: sl(),
      markAllNotificationsRead: sl(),
      markGroupRead: sl(),
      deleteNotification: sl(),
      deleteNotificationGroup: sl(),
      signalRService: sl(),
    ),
  );

  // Messages blocs & use cases
  registerLazyIfAbsent(sl, () => GetConversationsUseCase(sl()));
  registerLazyIfAbsent(sl, () => DeleteConversationUseCase(sl()));
  registerLazyIfAbsent(sl, () => ClearConversationUseCase(sl()));
  registerLazyIfAbsent(sl, () => MarkConversationAsReadUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => ConversationsBloc(
      getConversations: sl(),
      deleteConversation: sl(),
      markConversationAsRead: sl(),
      getUnreadCount: sl(),
      messageSignalRService: sl(),
    ),
  );
  registerLazyIfAbsent(sl, () => GetConversationMessagesUseCase(sl()));
  registerLazyIfAbsent(sl, () => SendMessageUseCase(sl()));
  registerLazyIfAbsent(sl, () => EditMessageUseCase(sl()));
  registerLazyIfAbsent(sl, () => DeleteMessageUseCase(sl()));
  registerFactoryIfAbsent(
    sl,
    () => ChatBloc(
      getMessages: sl(),
      sendMessage: sl(),
      editMessage: sl(),
      deleteMessage: sl(),
      clearConversation: sl(),
      markConversationAsRead: sl(),
      messageSignalRService: sl(),
      mediaApi: sl(),
    ),
  );
}

void unregisterSocialOnLogout(GetIt sl) {
  if (sl.isRegistered<FriendshipRepository>()) {
    try {
      sl<FriendshipRepository>().clearCache();
    } catch (e) {
      debugPrint('Error clearing friendship cache: $e');
    }
  }

  unregisterIfRegistered<FriendshipRepository>(sl);
  unregisterIfRegistered<FriendshipRemoteDataSource>(sl);
  unregisterIfRegistered<FriendshipApi>(sl);

  unregisterIfRegistered<FollowRemoteDataSource>(sl);
  unregisterIfRegistered<FollowRepository>(sl);

  unregisterIfRegistered<MessageRemoteDataSource>(sl);
  unregisterIfRegistered<MessageRepository>(sl);

  unregisterIfRegistered<DiscoverRemoteDataSource>(sl);
  unregisterIfRegistered<DiscoverRepository>(sl);
  unregisterIfRegistered<DiscoverApi>(sl);

  unregisterIfRegistered<JotsRemoteDataSource>(sl);
  unregisterIfRegistered<JotsRepository>(sl);
  unregisterIfRegistered<JotsApi>(sl);

  unregisterIfRegistered<PostRemoteDataSource>(sl);
  unregisterIfRegistered<PostRepository>(sl);
  unregisterIfRegistered<PostApi>(sl);
}
