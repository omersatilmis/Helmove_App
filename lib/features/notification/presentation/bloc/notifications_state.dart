import 'package:equatable/equatable.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/entities/notification_group_entity.dart';

/// Bildirim akışının kullanıcıya gösterdiği hata kimlikleri. Bloc'un
/// [BuildContext]'i olmadığı için metin değil kimlik taşınır.
enum NotificationsFeedback { loadFailed, deleteFailed, unexpected }

enum NotificationsStatus { initial, loading, success, failure }

class NotificationsState extends Equatable {
  final NotificationsStatus status;
  final List<NotificationGroupEntity> groups;
  final List<NotificationEntity> notifications; // SignalR real-time için
  final int unreadCount;
  final bool hasReachedMax;
  final int currentPage;
  final String? errorMessage;

  /// Uygulama kaynaklı hata kimliği; doluysa UI bunu çevirip gösterir.
  final NotificationsFeedback? feedback;

  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.groups = const [],
    this.notifications = const [],
    this.unreadCount = 0,
    this.hasReachedMax = false,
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
    int? currentPage,
    String? errorMessage,
    NotificationsFeedback? feedback,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      groups: groups ?? this.groups,
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      errorMessage: errorMessage ?? this.errorMessage,
      feedback: feedback ?? this.feedback,
    );
  }

  @override
  List<Object?> get props => [
        status,
        groups,
        notifications,
        unreadCount,
        hasReachedMax,
        currentPage,
        errorMessage,
        feedback,
      ];
}
