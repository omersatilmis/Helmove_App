// ============================================================
// GEZİNTİ MODU (Roaming) — SignalR payload'ları
// callhub üzerindeki Roam* event'leri için. signalr_payloads.dart'tan
// ayrı tutulur (o dosya zaten büyük).
// ============================================================

/// Gezinti modunda kimin seni görebileceği.
enum RoamVisibility {
  everyone,
  friends,
  none;

  static RoamVisibility fromWire(String? raw) {
    switch (raw?.toLowerCase().trim()) {
      case 'friends':
        return RoamVisibility.friends;
      case 'none':
        return RoamVisibility.none;
      default:
        return RoamVisibility.everyone;
    }
  }

  String get wireValue => name;
}

/// `RoamRiderUpdated` event'i ve snapshot içindeki tek sürücü.
/// lat/lng sunucu tarafında grid-snap'lidir (~250 m) — gerçek konum değildir.
class RoamRiderPayload {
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
  final DateTime? updatedAt;

  const RoamRiderPayload({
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
    this.updatedAt,
  });

  static RoamRiderPayload? tryParse(Map<String, dynamic> map) {
    final userId = _readInt(map, const ['userId', 'UserId']);
    final lat = _readDouble(map, const ['lat', 'Lat', 'latitude', 'Latitude']);
    final lng = _readDouble(map, const [
      'lng',
      'Lng',
      'longitude',
      'Longitude',
    ]);
    if (userId == null || lat == null || lng == null) return null;
    return RoamRiderPayload(
      userId: userId,
      fullName: _readString(map, const ['fullName', 'FullName']),
      username: _readString(map, const ['username', 'Username', 'userName']),
      profilePictureUrl: _readString(map, const [
        'profilePictureUrl',
        'ProfilePictureUrl',
      ]),
      lat: lat,
      lng: lng,
      heading: _readDouble(map, const ['heading', 'Heading', 'bearing']),
      speedKmh: _readDouble(map, const ['speedKmh', 'SpeedKmh', 'speed']),
      motoType: _readString(map, const ['motoType', 'MotoType']),
      ridingStyle: _readString(map, const ['ridingStyle', 'RidingStyle']),
      isFriend: _readBool(map, const ['isFriend', 'IsFriend']) ?? false,
      updatedAt: _readDateTime(map, const [
        'updatedAt',
        'UpdatedAt',
        'timestamp',
        'Timestamp',
      ]),
    );
  }
}

/// `RoamSnapshot` event'i — StartRoaming sonrası ve geohash hücre değişiminde
/// gelen tam durum (3×3 hücre penceresi).
class RoamSnapshotPayload {
  final List<RoamRiderPayload> riders;

  const RoamSnapshotPayload({required this.riders});

  static RoamSnapshotPayload? tryParse(Map<String, dynamic> map) {
    final rawRiders = map['riders'] ?? map['Riders'];
    final riders = <RoamRiderPayload>[];
    if (rawRiders is List) {
      for (final item in rawRiders) {
        if (item is! Map) continue;
        final rider = RoamRiderPayload.tryParse(
          Map<String, dynamic>.from(item),
        );
        if (rider != null) riders.add(rider);
      }
    }
    return RoamSnapshotPayload(riders: riders);
  }
}

/// `RoamRiderLeft` event'i — StopRoaming / TTL timeout / hücre terk /
/// hayalet moda geçiş.
class RoamRiderLeftPayload {
  final int userId;

  const RoamRiderLeftPayload({required this.userId});

  static RoamRiderLeftPayload? tryParse(Map<String, dynamic> map) {
    final userId = _readInt(map, const ['userId', 'UserId']);
    if (userId == null) return null;
    return RoamRiderLeftPayload(userId: userId);
  }
}

// ── Parse helpers (signalr_payloads.dart ile aynı desen; library-private
//    oldukları için burada kopyalanır) ──────────────────────────────────────

DateTime? _readDateTime(Map<String, dynamic> data, List<String> keys) {
  final text = _readString(data, keys);
  if (text == null) return null;
  return DateTime.tryParse(text);
}

String? _readString(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value == null || value is Map || value is List) continue;
    final text = value.toString().trim();
    if (text.isEmpty) continue;
    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') continue;
    return text;
  }
  return null;
}

int? _readInt(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value == null || value is Map || value is List) continue;
    if (value is int) return value;
    final parsed = int.tryParse(value.toString().trim());
    if (parsed != null) return parsed;
  }
  return null;
}

double? _readDouble(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value == null || value is Map || value is List) continue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    final parsed = double.tryParse(value.toString().trim());
    if (parsed != null) return parsed;
  }
  return null;
}

bool? _readBool(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is bool) return value;
    if (value == null || value is Map || value is List) continue;
    final text = value.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
  }
  return null;
}
