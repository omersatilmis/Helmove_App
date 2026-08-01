import 'package:equatable/equatable.dart';
/// Aramanın kullanıcıya gösterdiği bildirim türü. Bloc'un [BuildContext]'i
/// olmadığı için metin değil kimlik taşınır; çeviri UI'da yapılır. Teknik
/// detay (hata metni, faz adı) [CallError.detail] / [CallEnded.detail] ile
/// gelir ve çeviriye gömülür.
enum CallMessageKind {
  signalingFailed,
  permissionsNotGranted,
  startFailed,
  connectionFailed,
  sdpError,
  endedByYou,
  endedByRemote,
}


/// CallBloc State'leri — P2P Arama Durumları
///
/// Durum geçişleri:
/// CallInitial → CallOutgoing (arayan) veya CallIncoming (aranan)
/// CallOutgoing → CallConnecting → CallActive → CallEnded
/// CallIncoming → CallConnecting → CallActive → CallEnded
/// Herhangi bir state → CallEnded (hata, red, timeout)
abstract class CallState extends Equatable {
  const CallState();

  @override
  List<Object?> get props => [];
}

/// Boşta — Arama yok
class CallInitial extends CallState {
  const CallInitial();
}

/// Arıyor — Arama isteği gönderildi, cevap bekleniyor
class CallOutgoing extends CallState {
  final int targetUserId;
  final String? targetDisplayName;

  const CallOutgoing({required this.targetUserId, this.targetDisplayName});

  @override
  List<Object?> get props => [targetUserId, targetDisplayName];
}

/// Gelen arama — Telefon çalıyor (Kabul/Red ekranı)
class CallIncoming extends CallState {
  final int callerId;
  final String? callerDisplayName;
  final String? callerProfileImageUrl;

  const CallIncoming({
    required this.callerId,
    this.callerDisplayName,
    this.callerProfileImageUrl,
  });

  @override
  List<Object?> get props => [callerId, callerDisplayName, callerProfileImageUrl];
}

/// Bağlanıyor — WebRTC PeerConnection kuruluyor (ICE exchange)
class CallConnecting extends CallState {
  final int remoteUserId;

  const CallConnecting({required this.remoteUserId});

  @override
  List<Object?> get props => [remoteUserId];
}

/// Aktif arama — Bağlantı kuruldu, konuşuluyor
class CallActive extends CallState {
  final int remoteUserId;
  final bool isMicrophoneOn;
  final bool isSpeakerOn;
  final bool isBluetoothOn;
  final Duration callDuration;

  const CallActive({
    required this.remoteUserId,
    this.isMicrophoneOn = true,
    this.isSpeakerOn = false,
    this.isBluetoothOn = false,
    this.callDuration = Duration.zero,
  });

  CallActive copyWith({
    bool? isMicrophoneOn,
    bool? isSpeakerOn,
    bool? isBluetoothOn,
    Duration? callDuration,
  }) {
    return CallActive(
      remoteUserId: remoteUserId,
      isMicrophoneOn: isMicrophoneOn ?? this.isMicrophoneOn,
      isSpeakerOn: isSpeakerOn ?? this.isSpeakerOn,
      isBluetoothOn: isBluetoothOn ?? this.isBluetoothOn,
      callDuration: callDuration ?? this.callDuration,
    );
  }

  @override
  List<Object?> get props => [
    remoteUserId,
    isMicrophoneOn,
    isSpeakerOn,
    isBluetoothOn,
    callDuration,
  ];
}

/// Arama bitti
class CallEnded extends CallState {
  /// Sunucudan/karşı taraftan gelen ham gerekçe (varsa).
  final String? reason;
  final Duration? callDuration;

  /// Uygulama kaynaklı gerekçe kimliği; doluysa UI bunu çevirir.
  final CallMessageKind? kind;

  const CallEnded({this.reason, this.callDuration, this.kind});

  @override
  List<Object?> get props => [reason, callDuration, kind];
}

/// Hata durumu
class CallError extends CallState {
  /// Sunucudan gelen ham metin; [kind] doluysa boş olabilir.
  final String message;

  /// Uygulama kaynaklı hata kimliği; doluysa UI bunu çevirir.
  final CallMessageKind? kind;

  /// [kind] mesajına gömülecek teknik detay.
  final String? detail;

  const CallError({this.message = '', this.kind, this.detail});

  @override
  List<Object?> get props => [message, kind, detail];
}
