import 'package:equatable/equatable.dart';

abstract class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

// ── Grouped (yeni) ──────────────────────────────────────────────────────────
class GetGroupedNotificationsEvent extends NotificationsEvent {
  final int page;
  final bool preserveExisting;
  const GetGroupedNotificationsEvent({
    this.page = 1,
    this.preserveExisting = false,
  });

  @override
  List<Object?> get props => [page, preserveExisting];
}

class RefreshGroupedNotificationsEvent extends NotificationsEvent {}

class MarkGroupReadEvent extends NotificationsEvent {
  final int? actorId;
  final int type;
  const MarkGroupReadEvent({this.actorId, required this.type});

  @override
  List<Object?> get props => [actorId, type];
}

class DeleteNotificationGroupEvent extends NotificationsEvent {
  final int? actorId;
  final int type;
  final bool wasUnread;
  const DeleteNotificationGroupEvent({
    this.actorId,
    required this.type,
    this.wasUnread = false,
  });

  @override
  List<Object?> get props => [actorId, type, wasUnread];
}

class UpdateNotificationInviteStatusEvent extends NotificationsEvent {
  final int? actorId;
  final int type;
  final int sessionId;
  final String status; // 'Accepted' | 'Rejected'
  const UpdateNotificationInviteStatusEvent({
    this.actorId,
    required this.type,
    required this.sessionId,
    required this.status,
  });

  @override
  List<Object?> get props => [actorId, type, sessionId, status];
}

// ── Ortak ───────────────────────────────────────────────────────────────────
class GetUnreadCountEvent extends NotificationsEvent {}

class MarkAllNotificationsReadEvent extends NotificationsEvent {}

class NotificationReceivedEvent extends NotificationsEvent {
  final dynamic notification;
  const NotificationReceivedEvent(this.notification);

  @override
  List<Object?> get props => [notification];
}
