import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_logger.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/app_input_field.dart';
import '../../../../core/utils/friendship_error_mapper.dart';
import '../../../../core/di/injection_container.dart';
import '../bloc/chat/chat_bloc.dart';
import '../bloc/chat/chat_event.dart';
import '../bloc/chat/chat_state.dart';
import '../widgets/voice_recorder.dart';
import '../widgets/voice_player.dart';
import 'call_page.dart';

import '../../../../features/follow/presentation/bloc/action/follow_action_bloc.dart';
import '../../../../features/follow/presentation/bloc/action/follow_action_event.dart' as follow_events;
import '../../../../features/follow/presentation/bloc/action/follow_action_state.dart';
import '../../../../core/constants/report_enums.dart';
import '../../../../features/help/presentation/widgets/report_bottom_sheet.dart';
import 'package:helmove/features/messages/domain/entities/message_placeholders.dart';

class ChatPage extends StatelessWidget {
  final int otherUserId;
  final String firstName;
  final String lastName;
  final String username;
  final String? profileImageUrl;
  final bool initialIsOnline;
  final DateTime? initialLastSeen;

  const ChatPage({
    super.key,
    required this.otherUserId,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.profileImageUrl,
    this.initialIsOnline = false,
    this.initialLastSeen,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<ChatBloc>()
            ..add(
              LoadMessages(
                otherUserId,
                initialIsOnline: initialIsOnline,
                initialLastSeen: initialLastSeen,
              ),
            )
            ..add(MarkAsRead(otherUserId)),
        ),
        BlocProvider(
          create: (_) => sl<FollowActionBloc>(),
        ),
      ],
      child: ChatView(
        otherUserId: otherUserId,
        firstName: firstName,
        lastName: lastName,
        username: username,
        profileImageUrl: profileImageUrl,
        initialIsOnline: initialIsOnline,
        initialLastSeen: initialLastSeen,
      ),
    );
  }
}

class ChatView extends StatefulWidget {
  final int otherUserId;
  final String firstName;
  final String lastName;
  final String username;
  final String? profileImageUrl;
  final bool initialIsOnline;
  final DateTime? initialLastSeen;

  const ChatView({
    super.key,
    required this.otherUserId,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.profileImageUrl,
    required this.initialIsOnline,
    this.initialLastSeen,
  });

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _isTypingNotifier = ValueNotifier<bool>(false);
  int? _editingMessageId; // Mesaj düzenleme için ID

  final VoiceRecorderController _recorder = VoiceRecorderController();
  bool _isRecording = false;
  bool _isHoldRecording = false;
  DateTime? _recordStartedAt;

  String _presenceLabel({required bool isOnline, DateTime? lastSeen}) {
    final l10n = AppLocalizations.of(context)!;
    if (isOnline) {
      return l10n.onlineLower;
    }
    if (lastSeen != null) {
      final formatted = DateFormat(
        'dd.MM.yyyy HH:mm',
        Localizations.localeOf(context).languageCode,
      ).format(lastSeen.toLocal());
      return l10n.lastSeenAt(formatted);
    }
    return l10n.offlineLower;
  }


  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final isNotEmpty = _controller.text.trim().isNotEmpty;
      if (_isTypingNotifier.value != isNotEmpty) {
        _isTypingNotifier.value = isNotEmpty;
        // Notify Bloc about typing status
        context.read<ChatBloc>().add(
          UpdateTypingStatus(
            targetUserId: widget.otherUserId,
            isTyping: isNotEmpty,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _isTypingNotifier.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording({required bool isHold}) async {
    if (_isRecording) return;
    HapticFeedback.mediumImpact();
    final path = await _recorder.start();
    if (path == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.microphonePermissionRequired),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _isRecording = true;
      _isHoldRecording = isHold;
      _recordStartedAt = DateTime.now();
    });
  }

  Future<void> _stopAndSend() async {
    if (!_isRecording) return;
    final result = await _recorder.stop();
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _isHoldRecording = false;
      _recordStartedAt = null;
    });
    if (result == null) return;
    if (result.durationSeconds < 1) {
      try {
        await File(result.filePath).delete();
      } catch (e) {
        AppLogger.warning('ChatPage short voice cleanup failed: $e');
      }
      return;
    }
    if (!mounted) return;
    context.read<ChatBloc>().add(
      SendVoiceMessageEvent(
        receiverId: widget.otherUserId,
        filePath: result.filePath,
        durationSeconds: result.durationSeconds,
      ),
    );
  }

  Future<void> _cancelRecording() async {
    if (!_isRecording) return;
    final result = await _recorder.stop();
    if (result != null) {
      try {
        await File(result.filePath).delete();
      } catch (e) {
        AppLogger.warning('ChatPage cancelled voice cleanup failed: $e');
      }
    }
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _isHoldRecording = false;
      _recordStartedAt = null;
    });
  }

  Future<void> _pickAndSendAttachment(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (picked == null || !mounted) return;

      HapticFeedback.lightImpact();
      context.read<ChatBloc>().add(
        SendImageAttachmentEvent(
          receiverId: widget.otherUserId,
          filePath: picked.path,
          caption: _controller.text.trim().isEmpty
              ? null
              : _controller.text.trim(),
        ),
      );
      _controller.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.imagePickFailed('$e')),
        ),
      );
    }
  }

  /// "Sohbeti Temizle" — tek taraflı silme. Karşı tarafın sohbeti aynen kalır,
  /// bu yüzden onay metninde bunu açıkça söylüyoruz; kullanıcı "karşı taraftan
  /// da silinecek" sanmamalı. Geri alınamaz.
  Future<void> _confirmClearChat() async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surfaceContainerHigh,
        title: Text(l10n.clearChatTitle),
        content: Text(l10n.clearChatMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              l10n.giveUp,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.clear_chat,
              style: TextStyle(
                color: colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<ChatBloc>().add(ClearConversationEvent(widget.otherUserId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.chatClearedOnYourSide)),
    );
  }

  void _openAttachmentMenu() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: Text(AppLocalizations.of(context)!.selectFromGalleryAction),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSendAttachment(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded),
                title: Text(AppLocalizations.of(context)!.cameraLabel),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSendAttachment(ImageSource.camera);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.lightImpact();
    
    if (_editingMessageId != null) {
      // Dzenleme modu
      context.read<ChatBloc>().add(
        EditMessageEvent(_editingMessageId!, text),
      );
      setState(() {
        _editingMessageId = null;
      });
    } else {
      // Yeni mesaj
      context.read<ChatBloc>().add(
        SendMessageEvent(receiverId: widget.otherUserId, content: text),
      );
    }

    _controller.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Refined Tones
    final Color appBarBg = isDark
        ? AppColors.darkSurface
        : AppColors.lightBackground;
    final Color scaffoldBg = isDark
        ? AppColors.darkBackground
        : AppColors.lightSurface;
    final Color inputAreaBg = isDark
        ? AppColors.darkSurface
        : AppColors.lightBackground;
    final Color inputFieldBg = isDark
        ? AppColors.darkSurfaceContainer
        : AppColors.lightSurfaceContainer;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: _buildAppBar(theme, appBarBg),
      body: BlocListener<FollowActionBloc, FollowActionState>(
        listener: (context, state) {
          final l10n = AppLocalizations.of(context)!;
          if (state is BlockUserSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.user_blocked)),
            );
            if (Navigator.canPop(context)) Navigator.pop(context);
          } else if (state is FollowActionError) {
            final mappedMessage = FriendshipErrorMapper.mapForUi(
              rawMessage: state.message,
              l10n: l10n,
              fallback: l10n.errorOccurred,
            );

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(mappedMessage), backgroundColor: Colors.red),
            );
          }
        },
        child: Column(
          children: [
          Expanded(
            child: BlocConsumer<ChatBloc, ChatState>(
              listenWhen: (previous, current) {
                if (current is! ChatLoaded || current.errorMessage == null) {
                  return false;
                }
                final prevMsg = previous is ChatLoaded
                    ? previous.errorMessage
                    : null;
                return current.errorMessage != prevMsg;
              },
              listener: (context, state) {
                if (state is ChatLoaded && state.errorMessage != null) {
                  final l10n = AppLocalizations.of(context)!;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        state.errorMessage!.isNotEmpty
                            ? state.errorMessage!
                            : l10n.errorOccurred,
                      ),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              builder: (context, state) {
                if (state is ChatLoading) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: colorScheme.primary,
                    ),
                  );
                }

                if (state is ChatError) {
                  final l10n = AppLocalizations.of(context)!;
                  final displayMessage = switch (state.type) {
                    ChatErrorType.friendshipRequired =>
                      l10n.chatFriendshipRequiredMessage,
                    ChatErrorType.clearFailed => l10n.chatClearFailed,
                    ChatErrorType.generic => state.message.isNotEmpty
                        ? state.message
                        : l10n.errorOccurred,
                  };

                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Text(
                        displayMessage,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  );
                }

                if (state is ChatLoaded) {
                  final messages = state.messages;

                  if (messages.isEmpty) {
                    return _buildEmptyState(theme);
                  }

                  final maxBubbleWidth =
                      MediaQuery.sizeOf(context).width * 0.78;

                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];

                      // SIMPLE & ROBUST ALIGNMENT:
                      // If it's NOT from the other person, it's from ME.
                      final bool isMe = message.senderId != widget.otherUserId;

                      final bool isFirstInGroup =
                          index == messages.length - 1 ||
                          messages[index + 1].senderId != message.senderId;

                      final bool isLastInGroup =
                          index == 0 ||
                          messages[index - 1].senderId != message.senderId;

                      bool showDate = false;
                      final DateTime localSentAt = message.sentAt.toLocal();

                      if (index == messages.length - 1) {
                        showDate = true;
                      } else {
                        final olderMessage = messages[index + 1];
                        if (!_isSameDay(
                          localSentAt,
                          olderMessage.sentAt.toLocal(),
                        )) {
                          showDate = true;
                        }
                      }

                      return Column(
                        children: [
                          if (showDate) _DateChip(date: localSentAt),
                          RepaintBoundary(
                            child: _MessageBubble(
                              text: message.content,
                              time: localSentAt,
                              isMe: isMe,
                              isRead: message.isRead,
                              isFirstInGroup: isFirstInGroup,
                              isLastInGroup: isLastInGroup,
                              maxBubbleWidth: maxBubbleWidth,
                              attachmentUrl: message.attachmentUrl,
                              messageType: message.type,
                              attachmentDurationSeconds:
                                  message.attachmentDurationSeconds,
                              onEdit: (message.attachmentUrl == null &&
                                      message.type == 0)
                                  ? () {
                                      setState(() {
                                        _editingMessageId = message.id;
                                        _controller.text = message.content;
                                      });
                                    }
                                  : null,
                              onDelete: () {
                                context.read<ChatBloc>().add(DeleteMessageEvent(message.id));
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
          _buildInputArea(theme, inputAreaBg, inputFieldBg),
        ],
      ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme, Color bgColor) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return AppBar(
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leadingWidth: 40,
      titleSpacing: 8,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 36,
              height: 36,
              child: widget.profileImageUrl != null &&
                      widget.profileImageUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: widget.profileImageUrl!.toAbsoluteImageUrl(),
                      fit: BoxFit.cover,
                      memCacheWidth: 108,
                      memCacheHeight: 108,
                      placeholder: (_, _) => ColoredBox(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        child: Center(
                          child: Text(
                            widget.firstName.isNotEmpty
                                ? widget.firstName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (_, _, _) => ColoredBox(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        child: Center(
                          child: Text(
                            widget.firstName.isNotEmpty
                                ? widget.firstName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    )
                  : ColoredBox(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      child: Center(
                        child: Text(
                          widget.firstName.isNotEmpty
                              ? widget.firstName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BlocBuilder<ChatBloc, ChatState>(
              buildWhen: (previous, current) {
                if (previous is ChatLoaded && current is ChatLoaded) {
                  return previous.isOtherUserTyping !=
                          current.isOtherUserTyping ||
                      previous.isOtherUserOnline !=
                          current.isOtherUserOnline ||
                      previous.otherUserLastSeen != current.otherUserLastSeen;
                }
                return true;
              },
              builder: (context, state) {
                bool isTyping = false;
                bool isOnline = widget.initialIsOnline;
                DateTime? lastSeen = widget.initialLastSeen;
                if (state is ChatLoaded) {
                  isTyping = state.isOtherUserTyping;
                  isOnline = state.isOtherUserOnline;
                  lastSeen = state.otherUserLastSeen;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.firstName} ${widget.lastName}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      isTyping
                          ? AppLocalizations.of(context)!.chatTypingIndicator
                          : _presenceLabel(isOnline: isOnline, lastSeen: lastSeen),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isTyping
                            ? Colors.greenAccent
                            : (isOnline
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant),
                        fontWeight: FontWeight.w500,
                        fontStyle: isTyping
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.call_outlined, color: colorScheme.primary, size: 22),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CallPage(
                  targetUserId: widget.otherUserId,
                  targetDisplayName: '${widget.firstName} ${widget.lastName}'
                      .trim(),
                  targetProfileImageUrl: widget.profileImageUrl,
                  isOutgoing: true,
                ),
              ),
            );
          },
        ),
        PopupMenuButton<String>(
          icon: Icon(
            Icons.more_vert_rounded,
            color: colorScheme.primary,
            size: 22,
          ),
          color: isDark ? AppColors.darkSurfaceContainer : AppColors.lightSurfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: (value) {
            if (value == 'clear') {
              _confirmClearChat();
            } else if (value == 'block') {
              context.read<FollowActionBloc>().add(follow_events.BlockUserEvent(widget.otherUserId));
            } else if (value == 'report') {
              ReportBottomSheet.show(context, targetId: widget.otherUserId.toString(), targetType: ReportTargetType.user);
            }
          },
          itemBuilder: (BuildContext context) {
            final l10n = AppLocalizations.of(context)!;
            return <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, color: colorScheme.onSurfaceVariant, size: 20),
                    const SizedBox(width: 8),
                    Text(l10n.clear_chat),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'block',
                child: Row(
                  children: [
                    const Icon(Icons.block_rounded, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Text(l10n.block_user, style: const TextStyle(color: Colors.orange)),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.report_problem_outlined, color: colorScheme.error, size: 20),
                    const SizedBox(width: 8),
                    Text(l10n.report, style: TextStyle(color: colorScheme.error)),
                  ],
                ),
              ),
            ];
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(
          color: theme.dividerColor.withValues(alpha: 0.05),
          height: 0.5,
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Center(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(horizontal: 40),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.1)),
        ),
        child: Text(
          AppLocalizations.of(context)!.e2eeNotice,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea(ThemeData theme, Color containerBg, Color fieldBg) {
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      decoration: BoxDecoration(
        color: containerBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _isRecording
            ? RecordingHud(
                startedAt: _recordStartedAt ?? DateTime.now(),
                onCancel: _cancelRecording,
                onSend: _stopAndSend,
                onMaxReached: _stopAndSend,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_editingMessageId != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                              border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.edit_rounded, size: 14, color: colorScheme.primary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AppLocalizations.of(context)!.editMessageTitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  onPressed: () {
                                    setState(() {
                                      _editingMessageId = null;
                                      _controller.clear();
                                    });
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ),
                        AppInputField(
                          controller: _controller,
                          hint: _editingMessageId != null
                              ? AppLocalizations.of(context)!.editMessageHint
                              : AppLocalizations.of(context)!.typeHere,
                          maxLines: 5,
                          minLines: 1,
                          radius: 24,
                          showFocusBorder: false,
                          textInputAction: TextInputAction.newline,
                          prefixWidget: IconButton(
                            icon: Icon(
                              Icons.add_circle_outline_rounded,
                              color: colorScheme.primary,
                              size: 24,
                            ),
                            onPressed: _openAttachmentMenu,
                          ),
                          suffixWidget: null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<bool>(
                    valueListenable: _isTypingNotifier,
                    builder: (context, isTyping, child) {
                      final isSendMode = isTyping || _editingMessageId != null;
                      final iconData = isSendMode
                          ? Icons.send_rounded
                          : Icons.mic_rounded;
                      final button = Container(
                        height: 48,
                        width: 48,
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            iconData,
                            color: colorScheme.onPrimary,
                            size: 24,
                          ),
                        ),
                      );

                      if (isSendMode) {
                        return GestureDetector(
                          onTap: _sendMessage,
                          child: button,
                        );
                      }
                      // Mic mode: tap = preview-mode (toggle), longPress = quick hold
                      return GestureDetector(
                        onTap: () => _startRecording(isHold: false),
                        onLongPressStart: (_) =>
                            _startRecording(isHold: true),
                        onLongPressEnd: (_) {
                          if (_isRecording && _isHoldRecording) {
                            _stopAndSend();
                          }
                        },
                        child: button,
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }
}

// Mesaj balonu
class _MessageBubble extends StatelessWidget {
  final String text;
  final DateTime time;
  final bool isMe;
  final bool isRead;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final double maxBubbleWidth;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final String? attachmentUrl;
  final int messageType;
  final int? attachmentDurationSeconds;

  const _MessageBubble({
    required this.text,
    required this.time,
    required this.isMe,
    required this.isRead,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.maxBubbleWidth,
    this.onEdit,
    this.onDelete,
    this.attachmentUrl,
    this.messageType = 0,
    this.attachmentDurationSeconds,
  });


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bubbleColor = isMe
        ? colorScheme.primary
        : (isDark ? const Color(0xFF383838) : Colors.white);

    final textColor = isMe
        ? colorScheme.onPrimary
        : (isDark ? Colors.white : colorScheme.onSurface);

    final timeColor = isMe
        ? colorScheme.onPrimary.withValues(alpha: 0.7)
        : (isDark ? Colors.white70 : colorScheme.onSurfaceVariant);

    return GestureDetector(
      onLongPress: isMe ? () {
        HapticFeedback.mediumImpact();
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (context) => Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.copy_rounded),
                    title: Text(AppLocalizations.of(context)!.copy),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: text));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(AppLocalizations.of(context)!.copied),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  if (onEdit != null)
                    ListTile(
                      leading: const Icon(Icons.edit_rounded),
                      title: Text(AppLocalizations.of(context)!.edit),
                      onTap: () {
                        Navigator.pop(context);
                        onEdit!();
                      },
                    ),
                  if (onDelete != null)
                    ListTile(
                      leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                      title: Text(
                        AppLocalizations.of(context)!.delete,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        onDelete!();
                      },
                    ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      } : null,
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: maxBubbleWidth,
            minWidth: 60,
          ),
          margin: EdgeInsets.only(
            top: isFirstInGroup ? 4 : 1,
            bottom: 1,
            left: isMe ? 40 : 12,
            right: isMe ? 12 : 40,
          ),
          child: CustomPaint(
            painter: _BubblePainter(
              color: bubbleColor,
              isMe: isMe,
              showTail: isFirstInGroup,
              isDark: isDark,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isMe ? 10 : (isFirstInGroup ? 18 : 10),
                5,
                isMe ? (isFirstInGroup ? 18 : 10) : 10,
                5,
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12, right: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (attachmentUrl != null && messageType == 1)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl:
                                  attachmentUrl!.toAbsoluteImageUrl(),
                              fit: BoxFit.cover,
                              width: 240,
                              placeholder: (_, url) => Container(
                                width: 240,
                                height: 180,
                                color: Colors.black26,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                              errorWidget: (_, url, err) => Container(
                                width: 240,
                                height: 180,
                                color: Colors.black26,
                                child: const Icon(
                                  Icons.broken_image_outlined,
                                ),
                              ),
                            ),
                          ),
                        if (attachmentUrl != null && messageType == 2)
                          VoicePlayer(
                            url: attachmentUrl!,
                            durationSeconds: attachmentDurationSeconds,
                            foreground: textColor,
                            background: bubbleColor,
                          ),
                        if (text.isNotEmpty &&
                            messageType != 2 &&
                            !(messageType == 1 &&
                                text == kPhotoMessagePlaceholder))
                          Padding(
                            padding: EdgeInsets.only(
                              top: attachmentUrl != null ? 6 : 0,
                            ),
                            child: Text(
                              text,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: textColor,
                                fontSize: 16,
                                height: 1.2,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: -1,
                    right: 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          DateFormat('HH:mm').format(time),
                          style: TextStyle(
                            fontSize: 10,
                            color: timeColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 3),
                          Icon(
                            Icons.done_all_rounded,
                            size: 14,
                            color: isRead
                                ? const Color(0xFF69F0AE)
                                : colorScheme.onPrimary.withValues(alpha: 0.6),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Bubbles with tails custom painter
class _BubblePainter extends CustomPainter {
  final Color color;
  final bool isMe;
  final bool showTail;
  final bool isDark;

  _BubblePainter({
    required this.color,
    required this.isMe,
    required this.showTail,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();

    if (isMe) {
      path.addRRect(
        RRect.fromLTRBAndCorners(
          0,
          0,
          size.width - (showTail ? 8 : 0),
          size.height,
          topLeft: const Radius.circular(16),
          bottomLeft: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
          topRight: showTail ? Radius.zero : const Radius.circular(16),
        ),
      );
      if (showTail) {
        path.moveTo(size.width - 8, 0);
        path.lineTo(size.width, 0);
        path.lineTo(size.width - 8, 12);
        path.close();
      }
    } else {
      path.addRRect(
        RRect.fromLTRBAndCorners(
          showTail ? 8 : 0,
          0,
          size.width,
          size.height,
          topRight: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
          bottomLeft: const Radius.circular(16),
          topLeft: showTail ? Radius.zero : const Radius.circular(16),
        ),
      );
      if (showTail) {
        path.moveTo(8, 0);
        path.lineTo(0, 0);
        path.lineTo(8, 12);
        path.close();
      }
    }

    if (!isDark && !isMe) {
      canvas.drawShadow(path, Colors.black.withValues(alpha: 0.2), 2, false);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Tarih chip
class _DateChip extends StatelessWidget {
  final DateTime date;
  const _DateChip({required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          _getDateLabel(context, date),
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  String _getDateLabel(BuildContext context, DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final checkDate = DateTime(date.year, date.month, date.day);

    final l10n = AppLocalizations.of(context)!;
    if (checkDate == today) return l10n.todayUpper;
    if (checkDate == yesterday) return l10n.yesterdayUpper;
    return DateFormat(
      'd MMMM yyyy',
      Localizations.localeOf(context).languageCode,
    ).format(date).toUpperCase();
  }
}
