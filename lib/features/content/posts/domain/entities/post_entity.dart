import 'package:equatable/equatable.dart';

/// Post'a iliştirilmiş grup sürüşü özeti (feed'de sürüş kartı olarak çizilir).
/// Backend `ContentDto.groupRide` — sürüş silinmişse null gelir.
class PostGroupRideSummary extends Equatable {
  final int id;
  final String title;
  final String startLocation;
  final DateTime startDateTime;

  /// Planning | Active | InProgress | Completed | Cancelled | Postponed
  final String status;
  final String? difficulty;
  final String? ridingStyle;
  final String? coverImageUrl;
  final String? routeImageUrl;
  final int maxParticipants;
  final int currentParticipantCount;
  final String? organizerName;

  const PostGroupRideSummary({
    required this.id,
    required this.title,
    required this.startLocation,
    required this.startDateTime,
    required this.status,
    this.difficulty,
    this.ridingStyle,
    this.coverImageUrl,
    this.routeImageUrl,
    this.maxParticipants = 0,
    this.currentParticipantCount = 0,
    this.organizerName,
  });

  String get occupancyLabel => '$currentParticipantCount/$maxParticipants';

  @override
  List<Object?> get props => [
    id,
    title,
    startLocation,
    startDateTime,
    status,
    difficulty,
    ridingStyle,
    coverImageUrl,
    routeImageUrl,
    maxParticipants,
    currentParticipantCount,
    organizerName,
  ];
}

class PostEntity extends Equatable {
  final int id;
  final int type;
  final String text;
  final String? mediaUrl;
  final String? thumbnailUrl;
  final int visibility;
  final int userId;
  final String username;
  final String? userFirstName;
  final String? userLastName;
  final String? userProfileImage;
  final DateTime createdAt;
  final int likeCount;
  final int commentCount;
  final bool isLiked;

  /// Post bir grup sürüşünü paylaşıyorsa dolu; feed'de sürüş kartı çizilir.
  final PostGroupRideSummary? groupRide;

  const PostEntity({
    required this.id,
    required this.type,
    required this.text,
    this.mediaUrl,
    this.thumbnailUrl,
    required this.visibility,
    required this.userId,
    required this.username,
    this.userFirstName,
    this.userLastName,
    this.userProfileImage,
    required this.createdAt,
    this.likeCount = 0,
    this.commentCount = 0,
    this.isLiked = false,
    this.groupRide,
  });

  PostEntity copyWith({
    int? id,
    int? type,
    String? text,
    String? mediaUrl,
    String? thumbnailUrl,
    int? visibility,
    int? userId,
    String? username,
    String? userFirstName,
    String? userLastName,
    String? userProfileImage,
    DateTime? createdAt,
    int? likeCount,
    int? commentCount,
    bool? isLiked,
    PostGroupRideSummary? groupRide,
  }) {
    return PostEntity(
      id: id ?? this.id,
      type: type ?? this.type,
      text: text ?? this.text,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      visibility: visibility ?? this.visibility,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      userFirstName: userFirstName ?? this.userFirstName,
      userLastName: userLastName ?? this.userLastName,
      userProfileImage: userProfileImage ?? this.userProfileImage,
      createdAt: createdAt ?? this.createdAt,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      isLiked: isLiked ?? this.isLiked,
      groupRide: groupRide ?? this.groupRide,
    );
  }

  String get displayName {
    final first = userFirstName?.trim() ?? '';
    final last = userLastName?.trim() ?? '';
    final fullName = [first, last].where((part) => part.isNotEmpty).join(' ');
    if (fullName.isNotEmpty) {
      return fullName;
    }
    return username;
  }

  @override
  List<Object?> get props => [
    id,
    type,
    text,
    mediaUrl,
    thumbnailUrl,
    visibility,
    userId,
    username,
    userFirstName,
    userLastName,
    userProfileImage,
    createdAt,
    likeCount,
    commentCount,
    isLiked,
    groupRide,
  ];
}
