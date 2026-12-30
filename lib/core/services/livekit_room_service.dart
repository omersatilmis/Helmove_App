import 'dart:async';
import 'package:livekit_client/livekit_client.dart';

/// LiveKit SFU room bağlantı yönetimi.
/// Ses iletişimi için room'a bağlanma, mikrofon kontrolü ve participant
/// event'lerini stream olarak sunar.
class LiveKitRoomService {
  Room? _room;
  LocalParticipant? _localParticipant;

  // Gereksiz stream/Bloc rebuild'lerini kesmek için son yayınlanan değerler.
  ConnectionState? _lastConnectionState;
  String? _lastParticipantSignature;
  String? _lastSpeakerSignature;
  bool? _lastMicEnabled;
  String? _lastQualitySignature;

  // --- STREAM CONTROLLERS ---
  final _connectionStateController =
      StreamController<ConnectionState>.broadcast();
  final _participantsController =
      StreamController<List<RemoteParticipant>>.broadcast();
  final _activeSpeakersController =
      StreamController<List<Participant>>.broadcast();
  final _isMicEnabledController = StreamController<bool>.broadcast();
  final _qualityController =
      StreamController<Map<String, ConnectionQuality>>.broadcast();

  /// Room bağlantı durumu stream'i.
  Stream<ConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  /// Uzaktaki katılımcılar stream'i.
  Stream<List<RemoteParticipant>> get participantsStream =>
      _participantsController.stream;

  /// Aktif konuşmacılar stream'i.
  Stream<List<Participant>> get activeSpeakersStream =>
      _activeSpeakersController.stream;

  /// Mikrofon durumu stream'i.
  Stream<bool> get isMicEnabledStream => _isMicEnabledController.stream;

  /// Katılımcı bağlantı kalitesi stream'i (Identity -> Quality).
  Stream<Map<String, ConnectionQuality>> get qualityStream =>
      _qualityController.stream;

  /// Bağlı mı?
  bool get isConnected => _room?.connectionState == ConnectionState.connected;

  /// Mevcut room.
  Room? get room => _room;

  // ============================================================
  // BAĞLANTI YÖNETİMİ
  // ============================================================

  /// LiveKit room'a bağlan.
  /// [url] — LiveKit sunucu WebSocket URL'i (backend'den gelir).
  /// [token] — JWT token (backend'den gelir).
  /// [maxBitrate] — Sabit ses yayın bitrate'i (opsiyonel, default: 24 kbps).
  Future<void> connect(String url, String token, {int? maxBitrate}) async {
    // Önceki bağlantıyı temizle
    await disconnect();
    // Room oluştur
    _room = Room(
      roomOptions: RoomOptions(
        // Ses odalarında video adaptiveStream/dynacast gereksiz CPU/sinyal yükü yaratır.
        adaptiveStream: false,
        dynacast: false,
        // Sadece ses — video yok
        defaultAudioPublishOptions: AudioPublishOptions(
          encoding: AudioEncoding(
            maxBitrate: maxBitrate ?? 24000,
          ),
          dtx: true,
          red: true,
        ),
        // Audio işleme
        defaultAudioCaptureOptions: AudioCaptureOptions(
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true,
        ),
      ),
    );

    // Room event listener
    _room!.addListener(_onRoomEvent);

    // Sunucuya bağlan (mikrofon audio session oturduktan sonra açılır)
    try {
      await _room!.connect(url, token);

      _localParticipant = _room!.localParticipant;

      // İlk state güncelleme
      _emitParticipants();
      _emitMicState();
      _emitConnectionQualities();
    } catch (e) {
      await disconnect();
      rethrow;
    }
  }

  /// Room'dan bağlantıyı kes.
  Future<void> disconnect() async {
    if (_room != null) {
      _room!.removeListener(_onRoomEvent);
      await _room!.disconnect();
      await _room!.dispose();
      _room = null;
      _localParticipant = null;
    }
    _lastConnectionState = null;
    _lastParticipantSignature = null;
    _lastSpeakerSignature = null;
    _lastMicEnabled = null;
    _lastQualitySignature = null;
  }

  // ============================================================
  // MİKROFON KONTROLÜ
  // ============================================================

  /// Mikrofonu aç/kapat.
  Future<void> toggleMicrophone() async {
    if (_localParticipant == null) return;

    final enabled = _localParticipant!.isMicrophoneEnabled();
    await _localParticipant!.setMicrophoneEnabled(!enabled);
    _emitMicState();
  }

  /// Mikrofonu belirli bir duruma ayarla.
  Future<void> setMicrophoneEnabled(bool enabled) async {
    if (_localParticipant == null) return;
    await _localParticipant!.setMicrophoneEnabled(enabled);
    _emitMicState();
  }

  /// [NEW] Tüm uzak katılımcıların sesini aç/kapat (Playback Mute).
  /// Overlap sırasında yankıyı önlemek için kullanılır.
  void setIncomingAudioEnabled(bool enabled) {
    if (_room == null) return;

    for (final participant in _room!.remoteParticipants.values) {
      for (final publication in participant.audioTrackPublications) {
        // Track'i mute/unmute et (Subscription'ı kapatmak yerine sesi kısıyoruz/kapatıyoruz)
        publication.track?.mediaStreamTrack.enabled = enabled;
      }
    }
  }

  /// Ses ayarlarını dinamik olarak güncelle (Gürültü engelleme vb.)
  Future<void> updateAudioSettings({required bool noiseSuppression}) async {
    if (_localParticipant == null) return;
    // LiveKit'te capture ayarlarını güncellemek için mikrofonu yeni seçeneklerle tekrar set ediyoruz.
    // Mevcut durumu koruyarak sadece ayarları değiştiriyoruz.
    final currentEnabled = _localParticipant!.isMicrophoneEnabled();
    await _localParticipant!.setMicrophoneEnabled(
      currentEnabled,
      audioCaptureOptions: AudioCaptureOptions(
        echoCancellation: true,
        noiseSuppression: noiseSuppression,
        autoGainControl: noiseSuppression,
      ),
    );
  }

  /// Mikrofon şu an açık mı?
  bool get isMicrophoneEnabled =>
      _localParticipant?.isMicrophoneEnabled() ?? false;

  // ============================================================
  // KATILIMCI BİLGİLERİ
  // ============================================================

  /// Tüm uzak katılımcıların anlık listesi.
  List<RemoteParticipant> get remoteParticipants =>
      _room?.remoteParticipants.values.toList() ?? [];

  /// Toplam katılımcı sayısı (yerel + uzak).
  int get participantCount =>
      (_room?.remoteParticipants.length ?? 0) + (_room != null ? 1 : 0);

  // ============================================================
  // INTERNAL EVENT HANDLING
  // ============================================================

  void _onRoomEvent() {
    final room = _room;
    if (room == null) return;

    // Bağlantı durumu (yalnızca değiştiyse emit et).
    final connState = room.connectionState;
    if (connState != _lastConnectionState) {
      _lastConnectionState = connState;
      _connectionStateController.add(connState);
    }

    // Katılımcı değişimi.
    _emitParticipants();

    // Aktif konuşmacılar.
    final speakers = room.activeSpeakers;
    final speakerSig = speakers.map((s) => s.identity).join(',');
    if (speakerSig != _lastSpeakerSignature) {
      _lastSpeakerSignature = speakerSig;
      _activeSpeakersController.add(speakers);
    }

    // Bağlantı kaliteleri.
    _emitConnectionQualities();
  }

  void _emitParticipants() {
    final room = _room;
    if (room == null) return;
    final participants = room.remoteParticipants.values.toList();
    final sig = participants.map((p) => p.identity).join(',');
    if (sig == _lastParticipantSignature) return;
    _lastParticipantSignature = sig;
    _participantsController.add(participants);
  }

  void _emitMicState() {
    final enabled = isMicrophoneEnabled;
    if (enabled == _lastMicEnabled) return;
    _lastMicEnabled = enabled;
    _isMicEnabledController.add(enabled);
  }

  void _emitConnectionQualities() {
    final room = _room;
    if (room == null) return;

    final qualities = <String, ConnectionQuality>{};

    for (final participant in room.remoteParticipants.values) {
      qualities[participant.identity] = participant.connectionQuality;
    }

    final local = room.localParticipant;
    if (local != null) {
      qualities[local.identity] = local.connectionQuality;
    }

    final sig = qualities.entries
        .map((e) => '${e.key}:${e.value.index}')
        .join(',');
    if (sig == _lastQualitySignature) return;
    _lastQualitySignature = sig;
    _qualityController.add(qualities);
  }

  // ============================================================
  // CLEANUP
  // ============================================================

  /// Tüm kaynakları serbest bırak.
  Future<void> dispose() async {
    await disconnect();
    await _connectionStateController.close();
    await _participantsController.close();
    await _activeSpeakersController.close();
    await _isMicEnabledController.close();
    await _qualityController.close();
  }
}
