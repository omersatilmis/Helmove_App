import 'dart:convert';
import 'package:helmove/core/utils/app_logger.dart';
import '../../domain/entities/notification_group_entity.dart';

class NotificationGroupDto {
  final int? actorId;
  final String? actorUsername;
  final String? actorProfilePicture;
  final int type;
  final int count;
  final int latestNotificationId;
  final String latestTitle;
  final String? latestBody;
  final String? latestDataJson;
  final bool isRead;
  final DateTime lastActivityAt;

  NotificationGroupDto({
    this.actorId,
    this.actorUsername,
    this.actorProfilePicture,
    required this.type,
    required this.count,
    required this.latestNotificationId,
    required this.latestTitle,
    this.latestBody,
    this.latestDataJson,
    required this.isRead,
    required this.lastActivityAt,
  });

  factory NotificationGroupDto.fromJson(Map<String, dynamic> json) {
    int? parseNullableInt(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      return int.tryParse(v.toString());
    }

    int parseInt(dynamic v, int fallback) {
      if (v == null) return fallback;
      if (v is int) return v;
      final parsed = int.tryParse(v.toString());
      if (parsed != null) return parsed;
      final s = v.toString().toLowerCase().trim();
      switch (s) {
        case 'general':
          return 0;
        case 'friendrequest':
        case 'friend_request':
          return 1;
        case 'follow':
          return 2;
        case 'like':
          return 3;
        case 'comment':
          return 4;
        case 'voicesessioninvite':
        case 'voice_session_invite':
        case 'voicesession_invite':
          return 5;
        case 'grouprideinvite':
        case 'group_ride_invite':
        case 'groupride_invite':
        case 'group_invite':
          return 9;
        case 'directmessage':
        case 'direct_message':
        case 'chat':
          return 14;
        default:
          return fallback;
      }
    }

    String? normalizeLatestDataJson(Map<String, dynamic> source) {
      final raw = source['latestDataJson'] ?? source['dataJson'];
      if (raw is String) {
        final text = raw.trim();
        if (text.isNotEmpty && text != 'null') {
          return text;
        }
      } else if (raw != null) {
        try {
          return jsonEncode(raw);
        } catch (e) {
          AppLogger.warning('NotificationGroupDto dataJson encode failed: $e');
        }
      }

      final fallbackPayload = <String, dynamic>{};
      final sessionId = parseNullableInt(
        source['sessionId'] ?? source['voiceSessionId'],
      );
      final rideId = parseNullableInt(
        source['rideId'] ?? source['groupRideId'],
      );
      final groupName = source['groupName']?.toString();

      if (sessionId != null) {
        fallbackPayload['sessionId'] = sessionId;
      }
      if (rideId != null) {
        fallbackPayload['rideId'] = rideId;
      }
      if (groupName != null && groupName.trim().isNotEmpty) {
        fallbackPayload['groupName'] = groupName.trim();
      }

      return fallbackPayload.isEmpty ? null : jsonEncode(fallbackPayload);
    }

    return NotificationGroupDto(
      actorId: parseNullableInt(json['actorId']),
      actorUsername: json['actorUsername']?.toString(),
      actorProfilePicture: json['actorProfilePicture']?.toString(),
      type: parseInt(json['type'], 0),
      count: parseInt(json['count'], 1),
      latestNotificationId: parseInt(json['latestNotificationId'], 0),
      latestTitle: json['latestTitle']?.toString() ?? '',
      latestBody: json['latestBody']?.toString(),
      latestDataJson: normalizeLatestDataJson(json),
      isRead: json['isRead'] == true,
      lastActivityAt: json['lastActivityAt'] != null
          ? DateTime.tryParse(json['lastActivityAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  NotificationGroupEntity toEntity() => NotificationGroupEntity(
        actorId: actorId,
        actorUsername: actorUsername,
        actorProfilePicture: actorProfilePicture,
        type: type,
        count: count,
        latestNotificationId: latestNotificationId,
        latestTitle: latestTitle,
        latestBody: latestBody,
        latestDataJson: latestDataJson,
        isRead: isRead,
        lastActivityAt: lastActivityAt,
      );
}
