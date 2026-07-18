import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:signalr_netcore/signalr_client.dart';

import '../../../../core/services/models/roam_payloads.dart';
import '../../../../core/services/signalr_service.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../auth/data/datasources/auth_local_data_source.dart';
import '../../../group_ride/presentation/live_ride/live_ride_controller.dart';
import '../../domain/repositories/roaming_repository.dart';
import 'adaptive_location_profile.dart';
import 'roam_rider.dart';

/// Gezinti Modu (sosyal presence) beyni.
///
/// Singleton (DI). Kullanıcı "Gezintiye Başla" deyince [start] ile aktifleşir;
/// SignalR Roam event'lerini dinler, kendi konumunu adaptif profille yayınlar.
/// Harita (map_page) bunu [ChangeNotifier] olarak dinleyip yakındaki
/// sürücüleri çizer. Grup sürüşü canlı konumu başlarken [suspend] ile askıya
/// alınır (tek GPS tüketicisi ilkesi), sürüş bitince [resume] ile döner.
class RoamingController extends ChangeNotifier {
  final SignalRService _signalR;
  final AuthLocalDataSource _authLocalDataSource;
  final RoamingRepository _repository;
  final LiveRideController _liveRide;

  RoamingController(
    this._signalR,
    this._authLocalDataSource,
    this._repository,
    this._liveRide,
  ) {
    // Tek GPS tüketicisi ilkesi: grup sürüşü canlı konumu başlarken gezinti
    // yayını askıya alınır, sürüş bitince kaldığı yerden devam eder.
    _liveRide.addListener(_onLiveRideStateChanged);
  }

  void _onLiveRideStateChanged() {
    if (_liveRide.isActive) {
      suspend();
    } else {
      resume();
    }
  }

  // ── State ──────────────────────────────────────────────────────────────────
  bool _isActive = false;
  bool _isSuspended = false;
  RoamVisibility _visibility = RoamVisibility.everyone;
  bool _isGhost = false;
  String? _motoType;
  String? _ridingStyle;
  int? _myUserId;

  /// Konumu bilinen yakındaki sürücüler. Kendisi hariç.
  final Map<int, RoamRider> _riders = {};

  final AdaptiveLocationProfile _profile = AdaptiveLocationProfile();

  // ── Subscriptions / timers ──────────────────────────────────────────────────
  StreamSubscription? _snapshotSub;
  StreamSubscription? _riderUpdatedSub;
  StreamSubscription? _riderLeftSub;
  StreamSubscription<HubConnectionState>? _connSub;
  StreamSubscription<Position>? _gpsSub;
  Timer? _stationaryTimer;
  Timer? _pruneTimer;
  DateTime? _lastSentAt;
  Position? _lastPosition;
  HubConnectionState? _lastConnState;

  /// Bu süredir güncelleme gelmeyen rider haritadan düşürülür
  /// (sunucu TTL'ine karşı çifte emniyet).
  static const Duration _staleRiderAfter = Duration(minutes: 2);
  static const Duration _pruneInterval = Duration(seconds: 30);

  // ── Public getters ───────────────────────────────────────────────────────────
  bool get isActive => _isActive;
  bool get isSuspended => _isSuspended;

  /// Konum yayını fiilen çalışıyor mu (aktif ve askıda değil).
  bool get isBroadcasting => _isActive && !_isSuspended;
  bool get isGhost => _isGhost;
  RoamVisibility get visibility => _visibility;
  List<RoamRider> get riders => _riders.values.toList(growable: false);
  int get riderCount => _riders.length;
  RoamMotionState get motionState => _profile.state;

  // ── Lifecycle ────────────────────────────────────────────────────────────────

  /// Gezinti modunu başlatır. Konum alınamazsa veya SignalR bağlı değilse
  /// false döner (UI kullanıcıya bildirir).
  Future<bool> start({
    required RoamVisibility visibility,
    bool isGhost = false,
    String? motoType,
    String? ridingStyle,
  }) async {
    if (_isActive) return true;

    _myUserId = await _authLocalDataSource.getUserId();

    // Aktif grup sürüşü varken açılırsa askıda başlar; sürüş bitince
    // _onLiveRideStateChanged → resume() ile yayın kendiliğinden başlar.
    if (_liveRide.isActive) {
      _visibility = visibility;
      _isGhost = isGhost;
      _motoType = motoType;
      _ridingStyle = ridingStyle;
      _subscribeStreams();
      _isActive = true;
      _isSuspended = true;
      _startPruneTimer();
      notifyListeners();
      AppLogger.info('Roaming: askıda başlatıldı (grup sürüşü aktif)');
      return true;
    }

    final position = await _getCurrentPosition();
    if (position == null) {
      AppLogger.warning('Roaming: start iptal — konum alınamadı');
      return false;
    }

    _visibility = visibility;
    _isGhost = isGhost;
    _motoType = motoType;
    _ridingStyle = ridingStyle;

    _subscribeStreams();

    final ok = await _signalR.startRoaming(
      lat: position.latitude,
      lng: position.longitude,
      visibility: visibility,
      isGhost: isGhost,
      motoType: motoType,
      ridingStyle: ridingStyle,
    );
    if (!ok) {
      await _cancelStreamSubs();
      AppLogger.warning('Roaming: start iptal — SignalR invoke başarısız');
      return false;
    }

    _isActive = true;
    _isSuspended = false;
    _lastPosition = position;
    _lastSentAt = DateTime.now();
    _profile.reset();

    await _startGpsStream();
    _startPruneTimer();
    notifyListeners();
    AppLogger.info('Roaming: started visibility=${visibility.wireValue}');
    return true;
  }

  Future<void> stop() async {
    if (!_isActive) return;
    await _signalR.stopRoaming();
    await _teardown();
    notifyListeners();
    AppLogger.info('Roaming: stopped');
  }

  /// Grup sürüşü canlı konumu başlarken çağrılır — yayın durur, mod açık
  /// kalır (sürüş bitince [resume] ile kaldığı yerden devam eder).
  Future<void> suspend() async {
    if (!_isActive || _isSuspended) return;
    _isSuspended = true;
    await _signalR.stopRoaming();
    await _stopLocationPipeline();
    _riders.clear();
    notifyListeners();
    AppLogger.info('Roaming: suspended (grup sürüşü aktif)');
  }

  Future<void> resume() async {
    if (!_isActive || !_isSuspended) return;

    final position = await _getCurrentPosition();
    if (position == null) {
      AppLogger.warning('Roaming: resume başarısız — konum alınamadı');
      return;
    }

    final ok = await _signalR.startRoaming(
      lat: position.latitude,
      lng: position.longitude,
      visibility: _visibility,
      isGhost: _isGhost,
      motoType: _motoType,
      ridingStyle: _ridingStyle,
    );
    if (!ok) return;

    _isSuspended = false;
    _lastPosition = position;
    _lastSentAt = DateTime.now();
    _profile.reset();
    await _startGpsStream();
    notifyListeners();
    AppLogger.info('Roaming: resumed');
  }

  Future<void> _teardown() async {
    await _cancelStreamSubs();
    await _stopLocationPipeline();
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _isActive = false;
    _isSuspended = false;
    _myUserId = null;
    _lastSentAt = null;
    _lastPosition = null;
    _riders.clear();
    _profile.reset();
  }

  Future<void> _cancelStreamSubs() async {
    await _snapshotSub?.cancel();
    await _riderUpdatedSub?.cancel();
    await _riderLeftSub?.cancel();
    await _connSub?.cancel();
    _snapshotSub = null;
    _riderUpdatedSub = null;
    _riderLeftSub = null;
    _connSub = null;
    _lastConnState = null;
  }

  Future<void> _stopLocationPipeline() async {
    await _gpsSub?.cancel();
    _gpsSub = null;
    _stationaryTimer?.cancel();
    _stationaryTimer = null;
  }

  // ── SignalR streams ──────────────────────────────────────────────────────────

  void _subscribeStreams() {
    _snapshotSub = _signalR.roamSnapshotStream.listen(_onSnapshot);
    _riderUpdatedSub = _signalR.roamRiderUpdatedStream.listen(_onRiderUpdated);
    _riderLeftSub = _signalR.roamRiderLeftStream.listen(_onRiderLeft);
    _connSub = _signalR.connectionStateStream.listen(_onConnectionState);
  }

  void _onSnapshot(RoamSnapshotPayload payload) {
    if (!isBroadcasting) return;
    _riders.clear();
    for (final p in payload.riders) {
      if (p.userId == _myUserId) continue;
      _riders[p.userId] = _riderFromPayload(p);
    }
    notifyListeners();
  }

  void _onRiderUpdated(RoamRiderPayload payload) {
    if (!isBroadcasting) return;
    if (payload.userId == _myUserId) return;

    final existing = _riders[payload.userId];
    if (existing != null) {
      _riders[payload.userId] = existing.withLocation(
        lat: payload.lat,
        lng: payload.lng,
        heading: payload.heading,
        speedKmh: payload.speedKmh,
        updatedAt: payload.updatedAt ?? DateTime.now(),
      );
    } else {
      _riders[payload.userId] = _riderFromPayload(payload);
    }
    notifyListeners();
  }

  void _onRiderLeft(RoamRiderLeftPayload payload) {
    final removed = _riders.remove(payload.userId) != null;
    if (removed) notifyListeners();
  }

  RoamRider _riderFromPayload(RoamRiderPayload p) {
    return RoamRider(
      userId: p.userId,
      fullName: p.fullName,
      username: p.username,
      profilePictureUrl: p.profilePictureUrl,
      lat: p.lat,
      lng: p.lng,
      heading: p.heading,
      speedKmh: p.speedKmh,
      motoType: p.motoType,
      ridingStyle: p.ridingStyle,
      isFriend: p.isFriend,
      updatedAt: p.updatedAt ?? DateTime.now(),
    );
  }

  /// Reconnect'te sunucu tarafındaki presence (connection-scoped) düşmüş olur;
  /// StartRoaming ile yeniden kayıt olup REST snapshot ile listeyi tazeler.
  void _onConnectionState(HubConnectionState state) {
    final previous = _lastConnState;
    _lastConnState = state;
    if (!isBroadcasting) return;

    if (state == HubConnectionState.Connected &&
        previous != null &&
        previous != HubConnectionState.Connected) {
      _reRegisterAfterReconnect();
    } else if (state == HubConnectionState.Disconnected) {
      // Boşa GPS dinleme — bağlantı dönünce yeniden başlar.
      _stopLocationPipeline();
    }
  }

  Future<void> _reRegisterAfterReconnect() async {
    final position = await _getCurrentPosition() ?? _lastPosition;
    if (position == null || !isBroadcasting) return;

    await _signalR.startRoaming(
      lat: position.latitude,
      lng: position.longitude,
      visibility: _visibility,
      isGhost: _isGhost,
      motoType: _motoType,
      ridingStyle: _ridingStyle,
    );
    _lastPosition = position;
    _profile.reset();
    await _startGpsStream();
    await _refreshFromRest(position);
    AppLogger.info('Roaming: reconnect sonrası yeniden kayıt olundu');
  }

  Future<void> _refreshFromRest(Position position) async {
    final result = await _repository.fetchNearby(
      lat: position.latitude,
      lng: position.longitude,
    );
    result.fold(
      (failure) =>
          AppLogger.warning('Roaming: REST snapshot hatası ${failure.message}'),
      (riders) {
        if (!isBroadcasting) return;
        _riders.clear();
        for (final p in riders) {
          if (p.userId == _myUserId) continue;
          _riders[p.userId] = _riderFromPayload(p);
        }
        notifyListeners();
      },
    );
  }

  // ── GPS — adaptif yayın ──────────────────────────────────────────────────────

  Future<Position?> _getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      AppLogger.warning('Roaming: konum alınamadı: $e');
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
      AppLogger.warning('Roaming: GPS stream başlatılamadı: $e');
    }
  }

  void _onGpsPosition(Position position) {
    if (!isBroadcasting) return;

    _lastPosition = position;
    final now = DateTime.now();
    final speedKmh = position.speed.isFinite && position.speed >= 0
        ? position.speed * 3.6
        : null;

    final stateChanged = _profile.update(speedKmh, now);
    if (stateChanged && _profile.state == RoamMotionState.stationary) {
      // Sabit mod: stream'i kapat, seyrek heartbeat'e geç (pil tasarrufu).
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
    AppLogger.info('Roaming: sabit mod — GPS stream durdu, heartbeat başladı');
    _gpsSub?.cancel();
    _gpsSub = null;
    _stationaryTimer?.cancel();
    _stationaryTimer = Timer.periodic(
      AdaptiveLocationProfile.stationaryHeartbeat,
      (_) => _onStationaryTick(),
    );
  }

  Future<void> _onStationaryTick() async {
    if (!isBroadcasting) return;
    Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      // Konum alınamadıysa TTL yenilemek için son bilinenle heartbeat at.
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
      AppLogger.info('Roaming: hareket algılandı — GPS stream yeniden açıldı');
      _profile.reset();
      await _startGpsStream();
    }
  }

  void _sendLocation(Position position) {
    final speedKmh = position.speed.isFinite && position.speed >= 0
        ? position.speed * 3.6
        : null;
    final heading = position.heading.isFinite && position.heading >= 0
        ? position.heading
        : null;
    _signalR.updateRoamLocation(
      position.latitude,
      position.longitude,
      heading: heading,
      speedKmh: speedKmh,
    );
  }

  // ── Stale rider temizliği ────────────────────────────────────────────────────

  void _startPruneTimer() {
    _pruneTimer?.cancel();
    _pruneTimer = Timer.periodic(_pruneInterval, (_) => _pruneStaleRiders());
  }

  void _pruneStaleRiders() {
    if (_riders.isEmpty) return;
    final cutoff = DateTime.now().subtract(_staleRiderAfter);
    final before = _riders.length;
    _riders.removeWhere((_, rider) => rider.updatedAt.isBefore(cutoff));
    if (_riders.length != before) notifyListeners();
  }

  @override
  void dispose() {
    _liveRide.removeListener(_onLiveRideStateChanged);
    _teardown();
    super.dispose();
  }
}
