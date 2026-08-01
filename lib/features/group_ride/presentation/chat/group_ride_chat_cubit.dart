import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/core/error/error_handler.dart';
import 'package:helmove/core/services/signalr_service.dart';
import 'package:helmove/core/utils/app_logger.dart';

import '../../data/api/group_ride_chat_api.dart';
import '../../data/models/group_ride_message_model.dart';

enum GroupRideChatStatus { initial, loading, ready, failure }

class GroupRideChatState extends Equatable {
  final GroupRideChatStatus status;
  final List<GroupRideMessageModel> messages;

  /// Yukarı kaydırınca daha eski mesaj yükleniyor mu.
  final bool isLoadingMore;

  /// Sunucuda daha eski mesaj kaldı mı.
  final bool hasMore;

  final bool isSending;

  /// Sunucudan gelen açıklama; boşsa UI [errorCode] karşılığını gösterir.
  final String? errorMessage;
  final AppErrorCode? errorCode;

  const GroupRideChatState({
    this.status = GroupRideChatStatus.initial,
    this.messages = const [],
    this.isLoadingMore = false,
    this.hasMore = true,
    this.isSending = false,
    this.errorMessage,
    this.errorCode,
  });

  GroupRideChatState copyWith({
    GroupRideChatStatus? status,
    List<GroupRideMessageModel>? messages,
    bool? isLoadingMore,
    bool? hasMore,
    bool? isSending,
    String? errorMessage,
    AppErrorCode? errorCode,
  }) {
    return GroupRideChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      isSending: isSending ?? this.isSending,
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }

  @override
  List<Object?> get props => [
    status,
    messages,
    isLoadingMore,
    hasMore,
    isSending,
    errorMessage,
    errorCode,
  ];
}

/// Grup sürüşü sohbeti.
///
/// Mesajlar sunucuda kalıcı; sayfa açılınca son sayfa çekilir, yenileri
/// SignalR ile canlı düşer. Kendi gönderdiğimiz mesaj hem POST yanıtından hem
/// SignalR yayınından gelebileceği için id bazlı tekilleştirme yapılır.
class GroupRideChatCubit extends Cubit<GroupRideChatState> {
  static const int _pageSize = 50;

  final GroupRideChatApi _api;
  final SignalRService _signalR;
  final int rideId;

  StreamSubscription<GroupRideMessageModel>? _liveSub;

  GroupRideChatCubit({
    required GroupRideChatApi api,
    required SignalRService signalR,
    required this.rideId,
  }) : _api = api,
       _signalR = signalR,
       super(const GroupRideChatState());

  Future<void> load() async {
    emit(state.copyWith(status: GroupRideChatStatus.loading));

    // Canlı mesaj `ride_{rideId}` grubuna yayılıyor. Grup sayfası bu gruba
    // zaten katılıyor ama sohbet ekranı ona bağımlı kalmasın — en kötü ihtimalle
    // tekrar katılmış oluruz, sunucu tarafında zararsız.
    try {
      await _signalR.joinRideGroup(rideId.toString());
    } catch (e) {
      AppLogger.warning('GroupRideChat: ride grubuna katılınamadı: $e');
    }

    try {
      final messages = await _api.getMessages(rideId, limit: _pageSize);
      emit(
        state.copyWith(
          status: GroupRideChatStatus.ready,
          messages: messages,
          hasMore: messages.length >= _pageSize,
        ),
      );
      _listenLive();
    } catch (e) {
      _emitError(e);
    }
  }

  /// Yukarı kaydırıldığında bir önceki sayfayı ekler.
  Future<void> loadOlder() async {
    if (state.isLoadingMore || !state.hasMore || state.messages.isEmpty) return;

    emit(state.copyWith(isLoadingMore: true));
    try {
      final older = await _api.getMessages(
        rideId,
        beforeId: state.messages.first.id,
        limit: _pageSize,
      );
      emit(
        state.copyWith(
          messages: [...older, ...state.messages],
          isLoadingMore: false,
          hasMore: older.length >= _pageSize,
        ),
      );
    } catch (e) {
      // Geçmiş yüklenemedi — mevcut sohbeti bozmadan sessizce bırak.
      AppLogger.warning('GroupRideChat: eski mesajlar yüklenemedi: $e');
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<bool> send(String text) async {
    final content = text.trim();
    if (content.isEmpty || state.isSending) return false;

    emit(state.copyWith(isSending: true));
    try {
      final sent = await _api.sendMessage(rideId, content);
      if (sent != null) _appendMessage(sent);
      emit(state.copyWith(isSending: false));
      return true;
    } catch (e) {
      final exception = ErrorHandler.asAppException(e);
      emit(
        state.copyWith(
          isSending: false,
          errorMessage: exception.message.isEmpty ? null : exception.message,
          errorCode: exception.code,
        ),
      );
      return false;
    }
  }

  void _listenLive() {
    _liveSub?.cancel();
    _liveSub = _signalR.groupRideMessageStream
        .where((m) => m.groupRideId == rideId)
        .listen(_appendMessage);
  }

  /// Aynı mesaj iki kanaldan gelebilir (POST yanıtı + SignalR yayını).
  void _appendMessage(GroupRideMessageModel message) {
    if (state.messages.any((m) => m.id == message.id)) return;

    final updated = [...state.messages, message]
      ..sort((a, b) => a.id.compareTo(b.id));
    emit(
      state.copyWith(status: GroupRideChatStatus.ready, messages: updated),
    );
  }

  void _emitError(Object error) {
    final exception = ErrorHandler.asAppException(error);
    emit(
      state.copyWith(
        status: GroupRideChatStatus.failure,
        errorMessage: exception.message.isEmpty ? null : exception.message,
        errorCode: exception.code,
      ),
    );
  }

  @override
  Future<void> close() {
    _liveSub?.cancel();
    return super.close();
  }
}
