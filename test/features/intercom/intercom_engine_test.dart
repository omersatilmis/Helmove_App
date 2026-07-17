import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:dio/dio.dart';

import 'package:helmove/features/intercom/data/intercom_engine_impl.dart';
import 'package:helmove/features/intercom/domain/intercom_models.dart';
import 'package:helmove/core/services/signalr_service.dart';
import 'package:helmove/core/services/webrtc_service.dart';
import 'package:helmove/core/services/livekit_api.dart';
import 'package:helmove/core/services/livekit_room_service.dart';
import 'package:helmove/core/services/permissions_service.dart';
import 'package:helmove/core/services/audio_orchestrator_service.dart';
import 'package:helmove/core/services/app_session.dart';
import 'package:helmove/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:helmove/core/services/models/signalr_payloads.dart';
import 'package:helmove/features/voice_session/domain/enums/rtc_state.dart';
import 'package:audio_session/audio_session.dart';

// Manual Mocks for constructor dependencies
class MockAuthLocalDataSource implements AuthLocalDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockDio implements Dio {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockSignalRService extends SignalRService {
  MockSignalRService() : super(MockAuthLocalDataSource(), MockDio());

  final _headlessCallRequestController = StreamController<CallRequestPayload>.broadcast();
  final _headlessCallAcceptedController = StreamController<CallAcceptedPayload>.broadcast();
  final _headlessCallEndedController = StreamController<CallEndedPayload>.broadcast();
  final _headlessCallFailedController = StreamController<String>.broadcast();
  final _offerController = StreamController<SdpPayload>.broadcast();
  final _answerController = StreamController<SdpPayload>.broadcast();
  final _iceCandidateController = StreamController<IceCandidatePayload>.broadcast();
  final _signalDeliveryFailedController = StreamController<String>.broadcast();

  @override
  Stream<CallRequestPayload> get headlessCallRequestStream => _headlessCallRequestController.stream;
  @override
  Stream<CallAcceptedPayload> get headlessCallAcceptedStream => _headlessCallAcceptedController.stream;
  @override
  Stream<CallEndedPayload> get headlessCallEndedStream => _headlessCallEndedController.stream;
  @override
  Stream<String> get headlessCallFailedStream => _headlessCallFailedController.stream;
  @override
  Stream<SdpPayload> get offerStream => _offerController.stream;
  @override
  Stream<SdpPayload> get answerStream => _answerController.stream;
  @override
  Stream<IceCandidatePayload> get iceCandidateStream => _iceCandidateController.stream;
  @override
  Stream<String> get signalDeliveryFailedStream => _signalDeliveryFailedController.stream;

  @override
  Future<void> sendHeadlessCallRequest(String peerId) async {}
  @override
  Future<void> acceptHeadlessCall(String callerId) async {}
  @override
  Future<void> sendOffer(String peerId, String sdp) async {}
  @override
  Future<void> sendAnswer(String userId, String answerSdp) async {}
  @override
  Future<void> sendIceCandidatesBatch(String target, List<Map<String, dynamic>> batch) async {}
}

class MockWebRTCService extends WebRTCService {
  MockWebRTCService();

  final _connectionStateController = StreamController<rtc.RTCPeerConnectionState>.broadcast();
  final _onIceCandidateController = StreamController<rtc.RTCIceCandidate>.broadcast();

  @override
  Stream<rtc.RTCPeerConnectionState> get connectionState$ => _connectionStateController.stream;
  @override
  Stream<rtc.RTCIceCandidate> get onIceCandidate$ => _onIceCandidateController.stream;

  @override
  Future<void> initialize(List<Map<String, dynamic>> iceServers) async {}
  @override
  Future<void> startLocalStream() async {}
  @override
  Future<void> stopAll() async {}
  @override
  Future<rtc.RTCSessionDescription> createOffer() async {
    return rtc.RTCSessionDescription('sdp-offer', 'offer');
  }
  @override
  Future<rtc.RTCSessionDescription> createAnswer() async {
    return rtc.RTCSessionDescription('sdp-answer', 'answer');
  }
  @override
  Future<void> setRemoteDescription(String type, String sdp) async {}
  @override
  Future<void> handleAnswer(String userId, String sdp) async {}
  @override
  Future<void> addIceCandidate(String candidate, String? sdpMid, int? sdpMLineIndex) async {}
  @override
  Future<rtc.RTCSessionDescription?> restartIce() async {
    return rtc.RTCSessionDescription('sdp-restart-offer', 'offer');
  }
}

class MockLiveKitApi extends LiveKitApi {
  MockLiveKitApi() : super(MockDio());

  @override
  Future<Map<String, String>> getToken({
    required String roomName,
    required String identity,
    String? displayName,
    int ttlMinutes = 360,
  }) async {
    return {'token': 'dummy-token', 'url': 'ws://dummy-url'};
  }

  @override
  Future<Map<String, dynamic>> getIceServers() async {
    return {
      'iceServers': <Map<String, dynamic>>[]
    };
  }
}

class MockLiveKitRoomService extends LiveKitRoomService {
  MockLiveKitRoomService();

  final _connectionStateController = StreamController<lk.ConnectionState>.broadcast();
  final _activeSpeakersController = StreamController<List<lk.Participant>>.broadcast();
  final _isMicEnabledController = StreamController<bool>.broadcast();
  final _qualityController = StreamController<Map<String, lk.ConnectionQuality>>.broadcast();

  @override
  Stream<lk.ConnectionState> get connectionStateStream => _connectionStateController.stream;
  @override
  Stream<List<lk.Participant>> get activeSpeakersStream => _activeSpeakersController.stream;
  @override
  Stream<bool> get isMicEnabledStream => _isMicEnabledController.stream;
  @override
  Stream<Map<String, lk.ConnectionQuality>> get qualityStream => _qualityController.stream;

  @override
  Future<void> connect(String url, String token, {int? maxBitrate}) async {}
  @override
  Future<void> disconnect() async {}
  @override
  Future<void> setIncomingAudioEnabled(bool enabled) async {}
  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {}
}

class MockPermissionsService extends PermissionsService {
  @override
  Future<bool> ensureVoiceSessionPermissions({bool requestLocation = false}) async {
    return true;
  }
}

class MockAudioOrchestratorService extends AudioOrchestratorService {
  final _interruptionController = StreamController<AudioInterruptionEvent>.broadcast();

  @override
  Stream<AudioInterruptionEvent> get interruptionStream => _interruptionController.stream;

  @override
  Future<void> init() async {}
}

void main() {
  late IntercomEngineImpl engine;
  late MockSignalRService signalRService;
  late MockWebRTCService webRTCService;
  late MockLiveKitApi liveKitApi;
  late MockLiveKitRoomService liveKitRoomService;
  late MockPermissionsService permissionsService;
  late MockAudioOrchestratorService audioOrchestratorService;
  late AppSession appSession;

  setUp(() {
    signalRService = MockSignalRService();
    webRTCService = MockWebRTCService();
    liveKitApi = MockLiveKitApi();
    liveKitRoomService = MockLiveKitRoomService();
    permissionsService = MockPermissionsService();
    audioOrchestratorService = MockAudioOrchestratorService();
    appSession = AppSession();

    appSession.updateSession(currentUserId: 1);

    engine = IntercomEngineImpl(
      signalRService: signalRService,
      webRTCService: webRTCService,
      liveKitApi: liveKitApi,
      liveKitRoomService: liveKitRoomService,
      permissionsService: permissionsService,
      audioOrchestratorService: audioOrchestratorService,
      appSession: appSession,
    );
  });

  group('IntercomEngineImpl Integration/Transition Tests', () {
    test('Scenario 1: Quick join/leave glare (2 -> 3 -> 2 participants, <1s)', () async {
      final policy = IntercomPolicy(
        p2pDecisionDelay: Duration(milliseconds: 5),
        p2pDecisionDelayWarm: Duration(milliseconds: 5),
        sfuToP2pDelay: Duration(milliseconds: 5),
        participantChurnDebounce: Duration(milliseconds: 5),
      );
      await engine.start(policy: policy);

      // Initial state: 2 users -> target P2P
      final context1 = IntercomSessionContext(
        sessionId: 100,
        roomName: 'test-room',
        adminId: 1,
        localUserId: 1,
        activeParticipantUserIds: [1, 2],
      );
      await engine.attachSession(context1);
      
      // Wait for debounce timer to fire
      await Future.delayed(Duration(milliseconds: 15));
      expect(engine.snapshot.transport, equals(IntercomTransport.p2p));

      // 3 users joins -> should trigger transition to SFU
      final context2 = IntercomSessionContext(
        sessionId: 100,
        roomName: 'test-room',
        adminId: 1,
        localUserId: 1,
        activeParticipantUserIds: [1, 2, 3],
      );
      await engine.attachSession(context2);

      // Instantly one leaves (<1s) -> back to 2 users (target P2P)
      await engine.attachSession(context1);

      // Wait for debounce timer to fire
      await Future.delayed(Duration(milliseconds: 15));

      // Verify that after rapid changes, the target transport resolves to P2P
      expect(engine.snapshot.transport, equals(IntercomTransport.p2p));
    });

    test('Scenario 2: SFU connected but P2P handshake interrupted/canceled', () async {
      final policy = IntercomPolicy(
        p2pDecisionDelay: Duration(milliseconds: 5),
        p2pDecisionDelayWarm: Duration(milliseconds: 5),
        sfuToP2pDelay: Duration(milliseconds: 5),
        participantChurnDebounce: Duration(milliseconds: 5),
      );
      await engine.start(policy: policy);

      // 3 users -> SFU Mode
      final contextSfu = IntercomSessionContext(
        sessionId: 100,
        roomName: 'test-room',
        adminId: 1,
        localUserId: 1,
        activeParticipantUserIds: [1, 2, 3],
      );
      await engine.attachSession(contextSfu);
      
      // Wait for timers
      await Future.delayed(Duration(milliseconds: 2050));
      expect(engine.snapshot.transport, equals(IntercomTransport.sfu));

      // Emit connected state for LiveKit (SFU)
      liveKitRoomService._connectionStateController.add(lk.ConnectionState.connected);
      await Future.delayed(Duration.zero);
      expect(engine.snapshot.rtcStatus, equals(RtcConnectionStatus.sfuConnected));

      // Switch to 2 users -> triggers switchToP2p
      final contextP2p = IntercomSessionContext(
        sessionId: 100,
        roomName: 'test-room',
        adminId: 1,
        localUserId: 1,
        activeParticipantUserIds: [1, 2],
      );
      await engine.attachSession(contextP2p);
      
      // Wait for sfuToP2pTimer to fire
      await Future.delayed(Duration(milliseconds: 15));
      expect(engine.snapshot.transport, equals(IntercomTransport.p2p));

      // Rapidly switch back to 3 users before WebRTC connects (handshake interrupted)
      await engine.attachSession(contextSfu);
      await Future.delayed(Duration(milliseconds: 2050));
      expect(engine.snapshot.transport, equals(IntercomTransport.sfu));
    });

    test('Scenario 3: Reconnect with network flap', () async {
      final policy = IntercomPolicy(
        p2pDecisionDelay: Duration(milliseconds: 5),
        p2pDecisionDelayWarm: Duration(milliseconds: 5),
        sfuToP2pDelay: Duration(milliseconds: 5),
        participantChurnDebounce: Duration(milliseconds: 5),
      );
      await engine.start(policy: policy);

      // Start with P2P
      final context = IntercomSessionContext(
        sessionId: 100,
        roomName: 'test-room',
        adminId: 1,
        localUserId: 1,
        activeParticipantUserIds: [1, 2],
      );
      await engine.attachSession(context);
      
      // Wait for timer
      await Future.delayed(Duration(milliseconds: 15));

      // Emit WebRTC connected
      webRTCService._connectionStateController.add(rtc.RTCPeerConnectionState.RTCPeerConnectionStateConnected);
      await Future.delayed(Duration.zero);

      // Simulate connection failure (disconnect) -> enters reconnecting
      webRTCService._connectionStateController.add(rtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed);
      await Future.delayed(Duration.zero);
      expect(engine.snapshot.phase, equals(IntercomPhase.reconnecting));

      // Simulate network flap: connection recovers immediately
      webRTCService._connectionStateController.add(rtc.RTCPeerConnectionState.RTCPeerConnectionStateConnected);
      await Future.delayed(Duration.zero);
      expect(engine.snapshot.phase, equals(IntercomPhase.connected));
      expect(engine.snapshot.rtcStatus, equals(RtcConnectionStatus.p2pConnected));
    });
  });
}
