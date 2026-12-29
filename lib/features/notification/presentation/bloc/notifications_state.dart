import 'package:equatable/equatable.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/entities/notification_group_entity.dart';

/// Bildirim akışının kullanıcıya gösterdiği geri bildirim kimlikleri. Bloc'un
/// [BuildContext]'i olmadığı için metin değil kimlik taşınır.
enum NotificationsFeedback {
  loadFailed,
  deleteFailed,
  markAllReadFailed,
  allMarkedRead,
  unexpected,
}

enum NotificationsStatus { initial, loading, success, failure }

class NotificationsState extends Equatable {
  final NotificationsStatus status;
  final List<NotificationGroupEntity> groups;
  final List<NotificationEntity> notifications; // SignalR real-time için
  final int unreadCount;
  final bool hasReachedMax;
  final bool isLoadingMore;
  final int currentPage;
  final String? errorMessage;

  /// Uygulama kaynaklı geri bildirim kimliği; doluysa UI bunu çevirip gösterir.
  final NotificationsFeedback? feedback;

  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.groups = const [],
    this.notifications = const [],
    this.unreadCount = 0,
    this.hasReachedMax = false,
    this.isLoadingMore = false,
    this.currentPage = 1,
    this.errorMessage,
    this.feedback,
  });

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<NotificationGroupEntity>? groups,
    List<NotificationEntity>? notifications,
    int? unreadCount,
    bool? hasReachedMax,
    bool? isLoadingMore,
    int? currentPage,
    String? errorMessage,
    NotificationsFeedback? feedback,
    bool clearFeedback = false,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      groups: groups ?? this.groups,
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
      errorMessage: errorMessage ?? this.errorMessage,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
    );
  }

  @override
  List<Object?> get props => [
        status,
        groups,
        notifications,
        unreadCount,
        hasReachedMax,
        isLoadingMore,
        currentPage,
        errorMessage,
        feedback,
      ];
}
