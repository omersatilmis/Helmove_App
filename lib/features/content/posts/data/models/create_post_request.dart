class CreatePostRequest {
  final int type;
  final String text;
  final String? mediaUrl;
  final String? thumbnailUrl;
  final int visibility;

  /// Post bir grup sürüşünü paylaşıyorsa sürüşün id'si.
  final int? groupRideId;

  CreatePostRequest({
    required this.type,
    required this.text,
    this.mediaUrl,
    this.thumbnailUrl,
    required this.visibility,
    this.groupRideId,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'text': text,
      'mediaUrl': mediaUrl,
      'thumbnailUrl': thumbnailUrl,
      'visibility': visibility,
      if (groupRideId != null) 'groupRideId': groupRideId,
    };
  }
}
