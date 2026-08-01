import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/core/error/app_error_code_l10n.dart';
import 'package:helmove/core/services/signalr_service.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_avatar.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../../data/api/group_ride_chat_api.dart';
import '../../data/models/group_ride_message_model.dart';
import 'group_ride_chat_cubit.dart';

/// Grup sürüşü sohbeti — sürüş öncesi organizasyon içindir.
///
/// Sesli interkomun aksine **tier kısıtı yoktur**: free kullanıcı da yazar.
class GroupRideChatPage extends StatelessWidget {
  final int rideId;
  final String? rideTitle;

  const GroupRideChatPage({super.key, required this.rideId, this.rideTitle});

  @override
  Widget build(BuildContext context) {
    // GroupRideChatApi deferred DI kaydında; sayfa kayıt tamamlanmadan
    // açılırsa sl<> "not registered" atar (bkz. CommentsSheet'teki aynı hata).
    return FutureBuilder<void>(
      future: initDeferredFeatures(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return BlocProvider(
          create: (_) => GroupRideChatCubit(
            api: sl<GroupRideChatApi>(),
            signalR: sl<SignalRService>(),
            rideId: rideId,
          )..load(),
          child: _ChatView(rideTitle: rideTitle),
        );
      },
    );
  }
}

class _ChatView extends StatefulWidget {
  final String? rideTitle;

  const _ChatView({this.rideTitle});

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Liste ters çevrilmiş (reverse: true) — "sona yaklaşmak" en eski mesaja
  /// yaklaşmak demek, sayfalama tetikleyicisi orada.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<GroupRideChatCubit>().loadOlder();
    }
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;

    final sent = await context.read<GroupRideChatCubit>().send(text);
    if (!mounted) return;
    if (sent) {
      _controller.clear();
      // reverse:true listede "başa dönmek" en yeni mesaja gitmektir.
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final currentUserId = context.watch<AuthProvider>().currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.rideTitle ?? l10n.groupChatTitle),
        titleTextStyle: AppTextStyles.h3.copyWith(
          color: theme.colorScheme.onSurface,
          fontSize: 18,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: BlocConsumer<GroupRideChatCubit, GroupRideChatState>(
                listenWhen: (previous, current) =>
                    previous.errorMessage != current.errorMessage ||
                    previous.errorCode != current.errorCode,
                listener: (context, state) {
                  if (state.status == GroupRideChatStatus.failure) return;
                  final text = _errorText(state, l10n);
                  if (text == null) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(text),
                      backgroundColor: theme.colorScheme.error,
                    ),
                  );
                },
                builder: (context, state) {
                  if (state.status == GroupRideChatStatus.loading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.status == GroupRideChatStatus.failure) {
                    return _ErrorView(
                      message:
                          _errorText(state, l10n) ??
                          AppErrorCode.unknown.text(l10n),
                      onRetry: () => context.read<GroupRideChatCubit>().load(),
                      retryLabel: l10n.retry,
                    );
                  }

                  if (state.messages.isEmpty) {
                    return _EmptyView(text: l10n.groupChatEmpty);
                  }

                  // Sohbet en yeni altta; reverse ile açılışta dip görünür.
                  final reversed = state.messages.reversed.toList();
                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    itemCount:
                        reversed.length + (state.isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= reversed.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final message = reversed[index];
                      return _MessageBubble(
                        message: message,
                        isMine: message.senderId == currentUserId,
                      );
                    },
                  );
                },
              ),
            ),
            _Composer(
              controller: _controller,
              hint: l10n.groupChatHint,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }

  String? _errorText(GroupRideChatState state, AppLocalizations l10n) {
    if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
      return state.errorMessage;
    }
    return state.errorCode?.text(l10n);
  }
}

class _MessageBubble extends StatelessWidget {
  final GroupRideMessageModel message;
  final bool isMine;

  const _MessageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (message.isSystemMessage) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Text(
            message.content,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final bubbleColor = isMine
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final textColor = isMine
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMine) ...[
            AppAvatar(
              radius: 14,
              userId: message.senderId,
              overrideImageUrl: message.senderProfilePictureUrl,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMine ? 16 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        message.senderUsername,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  Text(
                    message.content,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: textColor,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.sentAt),
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 10,
                      color: textColor.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.hint,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        8,
        12,
        8 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: hint,
                counterText: '',
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          BlocBuilder<GroupRideChatCubit, GroupRideChatState>(
            buildWhen: (previous, current) =>
                previous.isSending != current.isSending,
            builder: (context, state) {
              return IconButton.filled(
                onPressed: state.isSending ? null : onSend,
                icon: state.isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final String text;

  const _EmptyView({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 44,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
