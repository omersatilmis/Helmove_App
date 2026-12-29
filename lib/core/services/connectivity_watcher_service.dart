import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:rxdart/rxdart.dart';
import 'signalr_service.dart';
import 'livekit_room_service.dart';

enum ConnectionStatusType {
  online,
  disconnected,
  reconnecting,
  connecting,
  failed,
}

/// Bağlantı durumu bildirimi türü. Metin UI'da (`ConnectionStatusL10n`)
/// üretilir; bu servisin [BuildContext]'i yok ve dile karar veremez.
enum ConnectionStatusKind {
  none,
  internetLost,
  serverReconnecting,
  serverLost,
  voiceConnecting,
  voiceLost,
}

class ConnectionStatus {
  final ConnectionStatusType type;
  final ConnectionStatusKind kind;
  final int priority; // Higher is more urgent

  const ConnectionStatus({
    required this.type,
    this.kind = ConnectionStatusKind.none,
    this.priority = 0,
  });

  static const none = ConnectionStatus(
    type: ConnectionStatusType.online,
    kind: ConnectionStatusKind.none,
    priority: -1,
  );
}

class ConnectivityWatcherService {
  final SignalRService _signalRService;
  final LiveKitRoomService _liveKitRoomService;

  final _statusController = BehaviorSubject<ConnectionStatus>.seeded(
    ConnectionStatus.none,
  );
  Stream<ConnectionStatus> get statusStream => _statusController.stream;

  /// Network tipi stream'i (wifi/mobile/none) — Smart Reconnect için.
  final _networkTypeController = BehaviorSubject<String>.seeded('unknown');
  Stream<String> get networkTypeStream => _networkTypeController.stream;

  ConnectivityWatcherService(this._signalRService, this._liveKitRoomService) {
    _init();
  }

  bool _hasSignalRConnectedOnce = false;
  Timer? _graceTimer;
  ConnectionStatus? _pendingStatus;

  /// Kısa ekran uyanma / arka plan dönüş geçişlerinde "Sunucu bağlantısı
  /// yenileniyor..." banner'ının her seferinde yanıp sönmesini önlemek için
  /// sessiz bekleme süresi.
  static const Duration _transientBannerGrace = Duration(seconds: 3);

  void _init() {
    CombineLatestStream.combine3(
      Connectivity().onConnectivityChanged,
      _signalRService.connectionStateStream,
      _liveKitRoomService.connectionStateStream.startWith(
        _liveKitRoomService.room?.connectionState ??
            ConnectionState.disconnected,
      ),
      (
        List<ConnectivityResult> net,
        HubConnectionState sig,
        ConnectionState lk,
      ) {
        return _calculateStatus(net, sig, lk);
      },
    ).listen(_handleCalculatedStatus);

    // Network type stream: WiFi/Mobile/None changes
    Connectivity().onConnectivityChanged.listen((results) {
      final type = _mapNetworkType(results);
      if (type != _networkTypeController.value) {
        _networkTypeController.add(type);
      }
    });
  }

  void _handleCalculatedStatus(ConnectionStatus status) {
    if (_statusController.isClosed) return;

    final isTransient =
        status.kind == ConnectionStatusKind.serverReconnecting ||
        status.kind == ConnectionStatusKind.serverLost ||
        status.kind == ConnectionStatusKind.voiceConnecting;

    if (!isTransient) {
      _graceTimer?.cancel();
      _graceTimer = null;
      _pendingStatus = null;
      _statusController.add(status);
      return;
    }

    // Banner zaten görünüyorsa geciktirmeden güncel durumu yansıt.
    if (_statusController.value.kind != ConnectionStatusKind.none) {
      _graceTimer?.cancel();
      _graceTimer = null;
      _pendingStatus = null;
      _statusController.add(status);
      return;
    }

    // Geçici kopmada ilk 3 sn sessiz kal; ardışık geçişlerde sayacı sıfırlama.
    _pendingStatus = status;
    if (_graceTimer != null) return;
    _graceTimer = Timer(_transientBannerGrace, () {
      _graceTimer = null;
      final pending = _pendingStatus;
      _pendingStatus = null;
      if (pending != null && !_statusController.isClosed) {
        _statusController.add(pending);
      }
    });
  }

  /// ConnectivityResult listesini okunabilir tipe çevir.
  String _mapNetworkType(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi)) return 'wifi';
    if (results.contains(ConnectivityResult.mobile)) return 'mobile';
    if (results.contains(ConnectivityResult.ethernet)) return 'ethernet';
    if (results.contains(ConnectivityResult.none)) return 'none';
    return 'other';
  }

  ConnectionStatus _calculateStatus(
    List<ConnectivityResult> net,
    HubConnectionState sig,
    ConnectionState lk,
  ) {
    // 1. Internet Check (Highest Priority)
    final hasInternet =
        net.isNotEmpty && !net.contains(ConnectivityResult.none);
    if (!hasInternet) {
      return const ConnectionStatus(
        type: ConnectionStatusType.disconnected,
        kind: ConnectionStatusKind.internetLost,
        priority: 100,
      );
    }

    // 2. SignalR Check
    if (sig == HubConnectionState.Connected) {
      _hasSignalRConnectedOnce = true;
    }

    if (sig == HubConnectionState.Reconnecting) {
      return const ConnectionStatus(
        type: ConnectionStatusType.reconnecting,
        kind: ConnectionStatusKind.serverReconnecting,
        priority: 80,
      );
    } else if (sig == HubConnectionState.Disconnected) {
      // Eğer daha önce hiç bağlanmadıysa, bu bir kopma değil "İlk Bağlantı" sürecidir.
      // Hata göstermek yerine "Bağlanıyor" veya boş durum dönebiliriz.
      if (!_hasSignalRConnectedOnce) {
        // İsterseniz burada 'Bağlanılıyor...' gibi bir durum da dönebilirsiniz
        // ancak kullanıcıyı rahatsız etmemek adına 'none' veya 'connecting' diyebiliriz.
        // Şimdilik sessiz kalması (none) en temizidir, veya connecting:
        return ConnectionStatus.none;
      }

      return const ConnectionStatus(
        type: ConnectionStatusType.disconnected,
        kind: ConnectionStatusKind.serverLost,
        priority: 70,
      );
    }

    // 3. LiveKit Check
    if (lk == ConnectionState.reconnecting) {
      return const ConnectionStatus(
        type: ConnectionStatusType.reconnecting,
        kind: ConnectionStatusKind.voiceConnecting,
        priority: 60,
      );
    } else if (lk == ConnectionState.disconnected &&
        _liveKitRoomService.room != null) {
      // room null değil ama disconnected ise bağlantı kopmuş demektir
      return const ConnectionStatus(
        type: ConnectionStatusType.disconnected,
        kind: ConnectionStatusKind.voiceLost,
        priority: 50,
      );
    }

    return ConnectionStatus.none;
  }

  /// Logout/oturum kapanışında çağrılır.
  ///
  /// Logout'ta SignalR KASITLI olarak kapatılır → [HubConnectionState.Disconnected].
  /// Bu, "Sunucu bağlantısı koptu" banner'ını yanlışlıkla tetikliyordu. Bağlanmışlık
  /// bayrağını sıfırlarız (sonraki Disconnected, "hiç bağlanmadı" sayılıp sessiz
  /// kalır) ve durumu anında temizleriz. Tekrar login'de SignalR bağlanınca bayrak
  /// yeniden true olur.
  void resetForLogout() {
    _hasSignalRConnectedOnce = false;
    _graceTimer?.cancel();
    _graceTimer = null;
    _pendingStatus = null;
    if (!_statusController.isClosed) {
      _statusController.add(ConnectionStatus.none);
    }
  }

  void dispose() {
    _graceTimer?.cancel();
    _graceTimer = null;
    _pendingStatus = null;
    _statusController.close();
    _networkTypeController.close();
  }
}
