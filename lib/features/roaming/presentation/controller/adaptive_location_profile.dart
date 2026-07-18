/// Gezinti modu için hareket durumuna göre GPS/gönderim profili.
///
/// Gezinti modu saatlerce açık kalabildiği için grup sürüşündeki agresif
/// 12 m / 3 sn deseni yerine adaptif bir strateji kullanılır: hızlandıkça
/// sıklaşır, durunca GPS stream tamamen kapanıp seyrek heartbeat'e düşer.
enum RoamMotionState { moving, slow, stationary }

class AdaptiveLocationProfile {
  static const double movingSpeedKmh = 10.0;
  static const double slowSpeedKmh = 2.0;

  /// Bu süre boyunca hız [slowSpeedKmh] altında kalırsa `stationary` sayılır.
  static const Duration stationaryAfter = Duration(minutes: 2);

  /// Sabit moddayken GPS stream kapalıdır; bu aralıkla tek konum okunup
  /// heartbeat gönderilir (sunucu TTL'i yenilenir).
  static const Duration stationaryHeartbeat = Duration(seconds: 90);

  /// GPS stream'i için distance filter (hareketli modlar).
  static const int gpsDistanceFilterMeters = 30;

  DateTime? _belowSlowSince;
  RoamMotionState _state = RoamMotionState.moving;

  RoamMotionState get state => _state;

  Duration get minSendInterval {
    switch (_state) {
      case RoamMotionState.moving:
        return const Duration(seconds: 10);
      case RoamMotionState.slow:
        return const Duration(seconds: 15);
      case RoamMotionState.stationary:
        return stationaryHeartbeat;
    }
  }

  /// Yeni hız örneğiyle durumu günceller. Durum değiştiyse true döner
  /// (çağıran GPS stream'i açıp kapatmaya karar verir).
  bool update(double? speedKmh, DateTime now) {
    final speed = (speedKmh != null && speedKmh.isFinite && speedKmh >= 0)
        ? speedKmh
        : 0.0;

    final RoamMotionState next;
    if (speed >= movingSpeedKmh) {
      _belowSlowSince = null;
      next = RoamMotionState.moving;
    } else if (speed >= slowSpeedKmh) {
      _belowSlowSince = null;
      next = RoamMotionState.slow;
    } else {
      _belowSlowSince ??= now;
      next = now.difference(_belowSlowSince!) >= stationaryAfter
          ? RoamMotionState.stationary
          : (_state == RoamMotionState.stationary
                ? RoamMotionState.stationary
                : RoamMotionState.slow);
    }

    if (next == _state) return false;
    _state = next;
    return true;
  }

  void reset() {
    _belowSlowSince = null;
    _state = RoamMotionState.moving;
  }
}
