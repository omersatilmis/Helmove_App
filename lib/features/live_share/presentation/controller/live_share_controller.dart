import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/services/signalr_service.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../roaming/presentation/controller/adaptive_location_profile.dart';
import '../../data/api/live_share_api.dart';

/// Canlı Konum Paylaşımı (premium) — yayıncı taraf beyni.
///
/// Singleton (DI). Kullanıcı "Canlı konumumu paylaş" deyince [start] ile
/// aktifleşir: REST'ten sessionId+token alır, callhub'da paylaşım grubunu
/// açar, konumunu [AdaptiveLocationProfile] ile (RoamingController ile aynı,
/// pil dostu kademe) yayınlar. `helmove://track/{token}` linkine sahip
/// kişiler `LiveTrackPage` üzerinden bu yayını izler. Backend hazır olmadan
/// SignalR/REST çağrıları sessizce başarısız olabilir — bkz.
/// `docs/backend_live_share_spec.md`.
class LiveShareController extends ChangeNotifier {
  final SignalRService _signalR;
  final LiveShareApi _api;

  LiveShareController(this._signalR, this._api);

  bool _isSharing = false;
  int? _sessionId;
  String? _token;

  final AdaptiveLocationProfile _profile = AdaptiveLocationProfile();
  StreamSubscription<Position>? _gpsSub;
  Timer? _stationaryTimer;
  DateTime? _lastSentAt;
  Position? _lastPosition;

  bool get isSharing => _isSharing;
  String? get token => _token;

  /// Paylaşım linki https'tir: WhatsApp vb. custom scheme'i (helmove://)
  /// tıklanabilir yapmaz. Uygulama yüklüyse Universal/App Link doğrudan
  /// uygulamayı açar; değilse backend'in fallback sayfası gösterilir.
  String? get shareLink =>
      _token == null ? null : 'https://api.helmove.com/track/$_token';

  /// Paylaşımı başlatır. Konum alınamazsa veya oturum oluşturulamazsa false
  /// döner (UI kullanıcıya bildirir). Çağrıdan önce SignalR runtime'ının
  /// hazır olduğundan emin olunmalı (`ensureCommunicationRuntimeStarted`).
  Future<bool> start() async {
    if (_isSharing) return true;

    final position = await _getCurrentPosition();
    if (position == null) {
      AppLogger.warning('LiveShare: start iptal — konum alınamadı');
      return false;
    }

    LiveShareSession session;
    try {
      session = await _api.createSession();
    } catch (e) {
      AppLogger.warning('LiveShare: start iptal — oturum oluşturulamadı: $e');
      return false;
    }

    final ok = await _signalR.startLocationShare(
      session.sessionId.toString(),
    );
    if (!ok) {
      AppLogger.warning('LiveShare: start iptal — SignalR invoke başarısız');
      return false;
    }

    _sessionId = session.sessionId;
    _token = session.token;
    _isSharing = true;
    _lastPosition = position;
    _lastSentAt = DateTime.now();
    _profile.reset();

    await _startGpsStream();
    notifyListeners();
    AppLogger.info('LiveShare: started token=${session.token}');
    return true;
  }

  Future<void> stop() async {
    if (!_isSharing) return;
    final sessionId = _sessionId;
    if (sessionId != null) {
      await _signalR.stopLocationShare(sessionId.toString());
      try {
        await _api.endSession(sessionId);
      } catch (e) {
        AppLogger.warning('LiveShare: endSession hatası: $e');
      }
    }
    await _teardown();
    notifyListeners();
    AppLogger.info('LiveShare: stopped');
  }

  /// Logout'ta çağrılır — backend'e haber vermeden yerel durumu sıfırlar.
  Future<void> clear() async {
    if (!_isSharing) return;
    await _teardown();
    notifyListeners();
  }

  Future<void> _teardown() async {
    await _stopLocationPipeline();
    _isSharing = false;
    _sessionId = null;
    _token = null;
    _lastSentAt = null;
    _lastPosition = null;
    _profile.reset();
  }

  Future<void> _stopLocationPipeline() async {
    await _gpsSub?.cancel();
    _gpsSub = null;
    _stationaryTimer?.cancel();
    _stationaryTimer = null;
  }

  // ── GPS — adaptif yayın (RoamingController ile aynı desen) ────────────────

  Future<Position?> _getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      AppLogger.warning('LiveShare: konum alınamadı: $e');
      return null;
    }
  }

  Future<void> _startGpsStream() async {
    await _stopLocationPipeline();
    try {
      const settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: AdaptiveLocationProfile.gpsDistanceFilterMeters,
      );
      _gpsSub = Geolocator.getPositionStream(locationSettings: settings).listen(
        _onGpsPosition,
        onError: (_) {},
      );
    } catch (e) {
      AppLogger.warning('LiveShare: GPS stream başlatılamadı: $e');
    }
  }

  void _onGpsPosition(Position position) {
    if (!_isSharing) return;

    _lastPosition = position;
    final now = DateTime.now();
    final speedKmh = position.speed.isFinite && position.speed >= 0
        ? position.speed * 3.6
        : null;

    final stateChanged = _profile.update(speedKmh, now);
    if (stateChanged && _profile.state == RoamMotionState.stationary) {
      _enterStationaryMode();
      return;
    }

    if (_lastSentAt != null &&
        now.difference(_lastSentAt!) < _profile.minSendInterval) {
      return;
    }
    _lastSentAt = now;
    _sendLocation(position);
  }

  void _enterStationaryMode() {
    AppLogger.info('LiveShare: sabit mod — GPS stream durdu, heartbeat başladı');
    _gpsSub?.cancel();
    _gpsSub = null;
    _stationaryTimer?.cancel();
    _stationaryTimer = Timer.periodic(
      AdaptiveLocationProfile.stationaryHeartbeat,
      (_) => _onStationaryTick(),
    );
  }

  Future<void> _onStationaryTick() async {
    if (!_isSharing) return;
    Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      final last = _lastPosition;
      if (last != null) _sendLocation(last);
      return;
    }

    final last = _lastPosition;
    final movedMeters = last == null
        ? double.infinity
        : Geolocator.distanceBetween(
            last.latitude,
            last.longitude,
            position.latitude,
            position.longitude,
          );
    _lastPosition = position;
    _lastSentAt = DateTime.now();
    _sendLocation(position);

    if (movedMeters > AdaptiveLocationProfile.gpsDistanceFilterMeters) {
      // Tekrar hareket başladı → stream moduna dön.
      _profile.reset();
      await _startGpsStream();
    }
  }

  void _sendLocation(Position position) {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final speedKmh = position.speed.isFinite && position.speed >= 0
        ? position.speed * 3.6
        : null;
    final heading = position.heading.isFinite && position.heading >= 0
        ? position.heading
        : null;
    _signalR.updateShareLocation(
      sessionId.toString(),
      position.latitude,
      position.longitude,
      heading: heading,
      speedKmh: speedKmh,
    );
  }

  @override
  void dispose() {
    _teardown();
    super.dispose();
  }
}
