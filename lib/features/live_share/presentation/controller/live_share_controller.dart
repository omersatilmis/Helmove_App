import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:signalr_netcore/signalr_client.dart';

import '../../../../core/services/models/live_share_payloads.dart';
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

  /// Sunucu oturumu `LiveShareCleanupWorker.SessionTtl` (150 sn) boyunca
  /// `UpdateShareLocation` gelmezse ölü sayar. GPS event'i hiç gelmese bile
  /// (sürücü duruyor, stream arka planda kısılmış) bu aralıkla son bilinen
  /// konum tekrar gönderilir — TTL yenilenir, izleyici "Yayın sona erdi"
  /// görmez. Aralık TTL'in üçte biri: iki kayıp beat'i tolere eder.
  static const Duration _keepAliveInterval = Duration(seconds: 45);

  bool _isSharing = false;
  int? _sessionId;
  String? _token;

  final AdaptiveLocationProfile _profile = AdaptiveLocationProfile();
  StreamSubscription<Position>? _gpsSub;
  StreamSubscription<LiveShareEndedPayload>? _endedSub;
  StreamSubscription<HubConnectionState>? _connSub;
  HubConnectionState? _lastConnState;
  Timer? _stationaryTimer;
  Timer? _keepAliveTimer;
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
    _profile.reset();

    // İlk konumu hemen yayınla: aksi halde sunucuda LastLat/LastLng null kalır,
    // linke tıklayan izleyici JoinShareGroup'ta ShareSnapshot alamaz ve ilk GPS
    // event'ine (30 m hareket) kadar boş haritada "Bağlanılıyor…" görür.
    _sendLocation(position);

    _listenShareEnded(session.token);
    _listenConnectionState();
    _startKeepAlive();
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
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
    await _endedSub?.cancel();
    _endedSub = null;
    await _connSub?.cancel();
    _connSub = null;
    _lastConnState = null;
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

  // ── Oturum ömrü — sunucu tarafı sonlandırma & reconnect ───────────────────

  /// Sunucu oturumu kapatırsa (TTL doldu, 6 saat sınırı, başka cihazdan yeni
  /// oturum) yayıncı UI'ı da kapansın: aksi halde harita "paylaşım açık"
  /// gösterirken izleyicilere hiçbir şey gitmez.
  void _listenShareEnded(String token) {
    _endedSub?.cancel();
    _endedSub = _signalR.shareEndedStream
        .where((p) => p.token == token)
        .listen((p) async {
          if (!_isSharing) return;
          AppLogger.info('LiveShare: sunucu yayını sonlandırdı (${p.reason})');
          await _teardown();
          notifyListeners();
        });
  }

  /// Reconnect'te SignalR grup üyeliği (connection-scoped) düşer; yayıncının
  /// `share:{token}` grubuna yeniden girmesi için StartLocationShare tekrar
  /// çağrılır ve son konum anında yayınlanır.
  void _listenConnectionState() {
    _connSub?.cancel();
    _lastConnState = null;
    _connSub = _signalR.connectionStateStream.listen(_onConnectionState);
  }

  void _onConnectionState(HubConnectionState state) {
    final previous = _lastConnState;
    _lastConnState = state;
    if (!_isSharing) return;

    if (state == HubConnectionState.Connected &&
        previous != null &&
        previous != HubConnectionState.Connected) {
      unawaited(_reRegisterAfterReconnect());
    }
  }

  Future<void> _reRegisterAfterReconnect() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;

    final ok = await _signalR.startLocationShare(sessionId.toString());
    if (!ok || !_isSharing) return;

    final position = _lastPosition;
    if (position != null) _sendLocation(position);
    AppLogger.info('LiveShare: reconnect sonrası yayın yeniden kaydedildi');
  }

  // ── Keepalive — GPS sussa da TTL'i besle ──────────────────────────────────

  void _startKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(_keepAliveInterval, (_) {
      if (!_isSharing) return;
      final sentAt = _lastSentAt;
      if (sentAt != null &&
          DateTime.now().difference(sentAt) < _keepAliveInterval) {
        return; // GPS zaten yayın yapıyor
      }
      final position = _lastPosition;
      if (position == null) return;
      _sendLocation(position);
    });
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

  /// Paylaşım linki share sheet'iyle (WhatsApp vb.) gönderildiği an uygulama
  /// arka plana düşer; düz [LocationSettings] ile konum akışı orada durur ve
  /// yayın TTL'e takılıp ölür. Bu yüzden Android'de foreground service,
  /// iOS'ta background location izni ile dinlenir (rota kaydıyla aynı desen).
  Future<void> _startGpsStream() async {
    await _stopLocationPipeline();
    try {
      final LocationSettings settings;
      if (Platform.isAndroid) {
        settings = AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: AdaptiveLocationProfile.gpsDistanceFilterMeters,
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'Canlı Konum',
            notificationText: 'Konumun arkadaşlarınla paylaşılıyor...',
            enableWakeLock: true,
          ),
        );
      } else {
        settings = AppleSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: AdaptiveLocationProfile.gpsDistanceFilterMeters,
          activityType: ActivityType.automotiveNavigation,
          pauseLocationUpdatesAutomatically: false,
          allowBackgroundLocationUpdates: true,
          showBackgroundLocationIndicator: true,
        );
      }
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
    _sendLocation(position);

    if (movedMeters > AdaptiveLocationProfile.gpsDistanceFilterMeters) {
      // Tekrar hareket başladı → stream moduna dön.
      _profile.reset();
      await _startGpsStream();
    }
  }

  /// Tek gönderim noktası — `_lastSentAt` burada güncellenir ki hem adaptif
  /// profil hem keepalive aynı zaman damgasını görsün.
  void _sendLocation(Position position) {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    _lastSentAt = DateTime.now();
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
