// ============================================================
// CANLI KONUM PAYLAŞIMI (Live Share) — SignalR payload'ları
// callhub üzerindeki Share* event'leri için. roam_payloads.dart ile aynı
// desen (parse helper'lar library-private oldukları için kopyalanır).
// Backend sözleşmesi: docs/backend_live_share_spec.md
// ============================================================

/// `ShareSnapshot` / `ShareLocationUpdate` event'lerindeki yayıncı konumu.
class LiveShareLocationPayload {
  final String token;
  final int publisherUserId;
  final String? publisherName;
  final String? publisherAvatarUrl;
  final double lat;
  final double lng;
  final double? heading;
  final double? speedKmh;
  final int? viewerCount;
  final DateTime? updatedAt;

  const LiveShareLocationPayload({
    required this.token,
    required this.publisherUserId,
    this.publisherName,
    this.publisherAvatarUrl,
    required this.lat,
    required this.lng,
    this.heading,
    this.speedKmh,
    this.viewerCount,
    this.updatedAt,
  });

  static LiveShareLocationPayload? tryParse(Map<String, dynamic> map) {
    final token = _readString(map, const ['token', 'Token']);
    final publisherUserId = _readInt(map, const [
      'publisherUserId',
      'PublisherUserId',
      'userId',
      'UserId',
    ]);
    final lat = _readDouble(map, const ['lat', 'Lat', 'latitude', 'Latitude']);
    final lng = _readDouble(map, const [
      'lng',
      'Lng',
      'longitude',
      'Longitude',
    ]);
    if (token == null || publisherUserId == null || lat == null || lng == null) {
      return null;
    }
    return LiveShareLocationPayload(
      token: token,
      publisherUserId: publisherUserId,
      publisherName: _readString(map, const ['publisherName', 'PublisherName', 'fullName', 'FullName']),
      publisherAvatarUrl: _readString(map, const [
        'publisherAvatarUrl',
        'PublisherAvatarUrl',
        'profilePictureUrl',
        'ProfilePictureUrl',
      ]),
      lat: lat,
      lng: lng,
      heading: _readDouble(map, const ['heading', 'Heading', 'bearing']),
      speedKmh: _readDouble(map, const ['speedKmh', 'SpeedKmh', 'speed']),
      viewerCount: _readInt(map, const ['viewerCount', 'ViewerCount']),
      updatedAt: _readDateTime(map, const [
        'updatedAt',
        'UpdatedAt',
        'timestamp',
        'Timestamp',
      ]),
    );
  }
}

/// `ShareEnded` event'i — yayıncı durdurdu / oturum süresi doldu.
class LiveShareEndedPayload {
  final String token;
  final String? reason;

  const LiveShareEndedPayload({required this.token, this.reason});

  static LiveShareEndedPayload? tryParse(Map<String, dynamic> map) {
    final token = _readString(map, const ['token', 'Token']);
    if (token == null) return null;
    return LiveShareEndedPayload(
      token: token,
      reason: _readString(map, const ['reason', 'Reason']),
    );
  }
}

// ── Parse helpers (roam_payloads.dart ile aynı desen) ───────────────────────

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
