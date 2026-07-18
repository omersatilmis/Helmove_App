/// Gezinti modunda haritada gösterilen diğer bir sürücünün durumu.
/// Konum sunucu tarafında grid-snap'lidir (~250 m) — gerçek konum değildir.
class RoamRider {
  final int userId;
  final String? fullName;
  final String? username;
  final String? profilePictureUrl;
  final double lat;
  final double lng;
  final double? heading;
  final double? speedKmh;
  final String? motoType;
  final String? ridingStyle;
  final bool isFriend;
  final DateTime updatedAt;

  const RoamRider({
    required this.userId,
    this.fullName,
    this.username,
    this.profilePictureUrl,
    required this.lat,
    required this.lng,
    this.heading,
    this.speedKmh,
    this.motoType,
    this.ridingStyle,
    this.isFriend = false,
    required this.updatedAt,
  });

  String get displayName {
    if (fullName != null && fullName!.trim().isNotEmpty) return fullName!;
    if (username != null && username!.trim().isNotEmpty) return username!;
    return 'Sürücü';
  }

  RoamRider withLocation({
    required double lat,
    required double lng,
    double? heading,
    double? speedKmh,
    required DateTime updatedAt,
  }) {
    return RoamRider(
      userId: userId,
      fullName: fullName,
      username: username,
      profilePictureUrl: profilePictureUrl,
      lat: lat,
      lng: lng,
      heading: heading ?? this.heading,
      speedKmh: speedKmh ?? this.speedKmh,
      motoType: motoType,
      ridingStyle: ridingStyle,
      isFriend: isFriend,
      updatedAt: updatedAt,
    );
  }
}
