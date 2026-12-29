import 'package:equatable/equatable.dart';
import '../../../domain/entities/message.dart';

abstract class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object> get props => [];
}

enum ChatErrorType { generic, friendshipRequired, clearFailed }

class ChatInitial extends ChatState {}

class ChatLoading extends ChatState {}

class ChatLoaded extends ChatState {
  final List<Message> messages;
  final bool isSending;
  final int otherUserId;
  final bool isOtherUserTyping;
  final bool isOtherUserOnline;
  final DateTime? otherUserLastSeen;
  final String? errorMessage;

  const ChatLoaded({
    required this.messages,
    this.isSending = false,
    required this.otherUserId,
    this.isOtherUserTyping = false,
    this.isOtherUserOnline = false,
    this.otherUserLastSeen,
    this.errorMessage,
  });

  ChatLoaded copyWith({
    List<Message>? messages,
    bool? isSending,
    int? otherUserId,
    bool? isOtherUserTyping,
    bool? isOtherUserOnline,
    DateTime? otherUserLastSeen,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatLoaded(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      otherUserId: otherUserId ?? this.otherUserId,
      isOtherUserTyping: isOtherUserTyping ?? this.isOtherUserTyping,
      isOtherUserOnline: isOtherUserOnline ?? this.isOtherUserOnline,
      otherUserLastSeen: otherUserLastSeen ?? this.otherUserLastSeen,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object> get props => [
    messages,
    isSending,
    otherUserId,
    isOtherUserTyping,
    isOtherUserOnline,
    otherUserLastSeen ?? '',
    errorMessage ?? '',
  ];
}

class ChatError extends ChatState {
  final String message;
  final ChatErrorType type;

  const ChatError(this.message, {this.type = ChatErrorType.generic});

  @override
  List<Object> get props => [message, type];
}
