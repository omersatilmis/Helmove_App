/// Grup sürüşü sohbet mesajı.
///
/// Aynı biçim hem REST listesinden hem SignalR `ReceiveGroupRideMessage`
/// olayından gelir; bu yüzden tek bir parse noktası var.
class GroupRideMessageModel {
  final int id;
  final int groupRideId;
  final int senderId;
  final String senderUsername;
  final String? senderProfilePictureUrl;
  final String content;
  final DateTime sentAt;
  final bool isSystemMessage;

  const GroupRideMessageModel({
    required this.id,
    required this.groupRideId,
    required this.senderId,
    required this.senderUsername,
    this.senderProfilePictureUrl,
    required this.content,
    required this.sentAt,
    this.isSystemMessage = false,
  });

  static GroupRideMessageModel? tryParse(Map<String, dynamic> json) {
    final id = _asInt(json['id']);
    if (id == null) return null;

    return GroupRideMessageModel(
      id: id,
      groupRideId: _asInt(json['groupRideId']) ?? 0,
      senderId: _asInt(json['senderId']) ?? 0,
      senderUsername: json['senderUsername']?.toString() ?? '',
      senderProfilePictureUrl: _asNonEmpty(json['senderProfilePictureUrl']),
      content: json['content']?.toString() ?? '',
      sentAt:
          DateTime.tryParse(json['sentAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      isSystemMessage: json['isSystemMessage'] == true,
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  static String? _asNonEmpty(Object? value) {
    final text = value?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  @override
  bool operator ==(Object other) =>
      other is GroupRideMessageModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
