import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../../../../core/constants/report_enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_input_field.dart';
import '../../../help/presentation/widgets/report_bottom_sheet.dart';
import '../../domain/entities/comment_entity.dart';
import '../bloc/comments_bloc.dart';
import '../bloc/comments_event.dart';
import '../bloc/comments_state.dart';

const int _commentsPageSize = 10;

class CommentsSheet extends StatefulWidget {
  final int contentId;
  final ValueChanged<int>? onCommentCountDelta;

  const CommentsSheet({
    super.key,
    required this.contentId,
    this.onCommentCountDelta,
  });

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  late final TextEditingController _commentController;
  late final FocusNode _commentFocusNode;

  /// [CommentsBloc] deferred DI kaydında (`_registerFeatureSingletons`) yer
  /// alıyor. Sheet, kayıt tamamlanmadan açılırsa `sl<CommentsBloc>()`
  /// "not registered" atıp çöküyordu — sheet beş ayrı yerden doğrudan
  /// `showModalBottomSheet` ile açıldığı için beklemeyi widget'ın kendisi
  /// üstlenir. `initDeferredFeatures` idempotent, tekrar çağrılması zararsız.
  late final Future<void> _diReady = initDeferredFeatures();

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
    _commentFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _handleReply(String username) {
    final prefix = '@$username ';
    _commentController.value = TextEditingValue(
      text: prefix,
      selection: TextSelection.collapsed(offset: prefix.length),
    );
    _commentFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _diReady,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Container(
            height: 220,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkBackground
                  : AppColors.lightBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: const Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        return _buildSheet(context);
      },
    );
  }

  Widget _buildSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetColor =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;

    return BlocProvider(
      create: (context) => sl<CommentsBloc>()
        ..add(
          LoadCommentsEvent(
            contentId: widget.contentId,
            page: 1,
            limit: _commentsPageSize,
          ),
        ),
      child: MultiBlocListener(
        listeners: [
          BlocListener<CommentsBloc, CommentsState>(
            listenWhen: (previous, current) =>
                previous.mutationRevision != current.mutationRevision,
            listener: (context, state) {
              final delta = state.lastMutationDelta;
              if (delta != 0) {
                widget.onCommentCountDelta?.call(delta);
              }
            },
          ),
          // Yorum gönderimi başarısız olduğunda kullanıcıya haber ver.
          // Bloc bu durumda yalnızca errorMessage'ı dolduruyor, status'u
          // failure yapmıyor; alttaki hata görünümü de sadece liste boşken
          // çıktığı için hata sessizce kayboluyordu (ör. içerik filtresine
          // takılan yorum).
          BlocListener<CommentsBloc, CommentsState>(
            listenWhen: (previous, current) =>
                previous.isPostingComment &&
                !current.isPostingComment &&
                current.errorMessage != null,
            listener: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    errorTextOr(state.errorMessage, l10n.errorOccurred),
                  ),
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
              );
            },
          ),
        ],
        child: _KeyboardInsetProvider(
          child: DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            expand: false,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: sheetColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    const _SheetHeader(),
                    Expanded(
                      child: _CommentsList(
                        scrollController: scrollController,
                        contentId: widget.contentId,
                        onReply: _handleReply,
                      ),
                    ),
                    _CommentInputArea(
                      contentId: widget.contentId,
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// KEYBOARD INSET BRIDGE
// Only `_CommentInputArea` subscribes to keyboard frame updates so the
// `DraggableScrollableSheet` and comments list never rebuild during animation.
// -----------------------------------------------------------------------------
class _KeyboardInsetProvider extends StatelessWidget {
  final Widget child;

  const _KeyboardInsetProvider({required this.child});

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;

    return _KeyboardInsetScope(
      keyboardInset: keyboardInset,
      safeBottom: safeBottom,
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: child,
      ),
    );
  }
}

class _KeyboardInsetScope extends InheritedWidget {
  final double keyboardInset;
  final double safeBottom;

  const _KeyboardInsetScope({
    required this.keyboardInset,
    required this.safeBottom,
    required super.child,
  });

  static _KeyboardInsetScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<_KeyboardInsetScope>();
    assert(scope != null, 'No _KeyboardInsetScope found in context');
    return scope!;
  }

  @override
  bool updateShouldNotify(_KeyboardInsetScope oldWidget) =>
      keyboardInset != oldWidget.keyboardInset ||
      safeBottom != oldWidget.safeBottom;
}

// -----------------------------------------------------------------------------
// 1. HEADER WIDGET
// -----------------------------------------------------------------------------
class _SheetHeader extends StatelessWidget {
  const _SheetHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;

    return BlocBuilder<CommentsBloc, CommentsState>(
      buildWhen: (prev, curr) => prev.comments.length != curr.comments.length,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: isDark ? 0.22 : 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppLocalizations.of(context)!.commentsTitle,
                    style: AppTextStyles.h3.copyWith(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: cs.onSurface,
                    ),
                  ),
                  if (state.comments.isNotEmpty) ...[
                    const SizedBox(width: 7),
                    Text(
                      '${state.comments.length}',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// 2. LIST WIDGET
// -----------------------------------------------------------------------------
class _CommentsList extends StatelessWidget {
  final ScrollController scrollController;
  final int contentId;
  final ValueChanged<String> onReply;

  const _CommentsList({
    required this.scrollController,
    required this.contentId,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return BlocBuilder<CommentsBloc, CommentsState>(
      builder: (context, state) {
        if (state.status == CommentsStatus.loading && state.comments.isEmpty) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }

        if (state.status == CommentsStatus.failure && state.comments.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 36,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    errorTextOr(
                      state.errorMessage,
                      AppLocalizations.of(context)!.errorOccurred,
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (state.comments.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 46,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppLocalizations.of(context)!.noCommentsYet,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (!state.hasReachedMax &&
                state.status != CommentsStatus.loading &&
                scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent * 0.9) {
              context.read<CommentsBloc>().add(
                LoadCommentsEvent(
                  contentId: contentId,
                  page: state.currentPage + 1,
                  limit: _commentsPageSize,
                ),
              );
            }
            return true;
          },
          child: ListView.separated(
            controller: scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 6, 10, 14),
            itemCount: state.hasReachedMax
                ? state.comments.length
                : state.comments.length + 1,
            separatorBuilder: (c, i) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              if (index >= state.comments.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: CircularProgressIndicator.adaptive(),
                  ),
                );
              }
              final comment = state.comments[index];
              return _CommentItem(
                comment: comment,
                contentId: contentId,
                onReply: onReply,
              );
            },
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// 3. COMMENT ITEM
// -----------------------------------------------------------------------------
class _CommentItem extends StatelessWidget {
  final CommentEntity comment;
  final int contentId;
  final ValueChanged<String> onReply;

  const _CommentItem({
    required this.comment,
    required this.contentId,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: AppAvatar(
            radius: 17,
            overrideImageUrl: comment.userAvatar,
            userId: comment.userId,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      comment.username,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        letterSpacing: -0.1,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '·',
                    style: TextStyle(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatTimeAgo(context, comment.createdAt),
                    style: TextStyle(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                comment.text,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 14,
                  height: 1.42,
                  color: cs.onSurface.withValues(alpha: 0.92),
                ),
              ),
              const SizedBox(height: 5),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onReply(comment.username),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    AppLocalizations.of(context)!.reply,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.68),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _CommentMoreButton(comment: comment, contentId: contentId),
      ],
    );
  }

  String _formatTimeAgo(BuildContext context, DateTime dateTime) {
    final l10n = AppLocalizations.of(context)!;
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays > 7) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
    if (difference.inDays >= 1) return l10n.time_day_short(difference.inDays);
    if (difference.inHours >= 1) return l10n.time_hour_short(difference.inHours);
    if (difference.inMinutes >= 1) {
      return l10n.time_minute_short(difference.inMinutes);
    }
    return l10n.now;
  }
}

// -----------------------------------------------------------------------------
// 4. COMMENT MORE BUTTON
// -----------------------------------------------------------------------------
class _CommentMoreButton extends StatelessWidget {
  final CommentEntity comment;
  final int contentId;

  const _CommentMoreButton({required this.comment, required this.contentId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    final currentUserId = context.select(
      (CommentsBloc bloc) => bloc.state.currentUserId,
    );

    final bool isOwner =
        currentUserId != null &&
        currentUserId > 0 &&
        currentUserId == comment.userId;

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 140),
      icon: SizedBox(
        width: 32,
        height: 32,
        child: Icon(
          Icons.more_horiz_rounded,
          size: 18,
          color: cs.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
      color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark
              ? AppColors.darkNeutralSoftBorder
              : AppColors.lightNeutralSoftBorder,
          width: 0.8,
        ),
      ),
      elevation: isDark ? 6 : 3,
      offset: const Offset(-6, 28),
      onSelected: (value) {
        if (value == 'delete') _showDeleteDialog(context);
        if (value == 'report') {
          ReportBottomSheet.show(
            context,
            targetId: comment.id.toString(),
            // Yorum ile içerik ayrı hedef türleri: backend mükerrer şikayeti
            // (tür + id) çiftiyle kontrol ettiğinden aynı id'li post ile yorum
            // birbirini bloklamamalı.
            targetType: ReportTargetType.comment,
          );
        }
      },
      itemBuilder: (context) => [
        if (isOwner)
          _buildPopupItem(
            context,
            'delete',
            Icons.delete_outline_rounded,
            AppLocalizations.of(context)!.delete,
            color: isDark
                ? AppColors.darkDangerSoftText
                : AppColors.lightDangerSoftText,
          ),
        if (!isOwner)
          _buildPopupItem(
            context,
            'report',
            Icons.report_gmailerrorred_rounded,
            AppLocalizations.of(context)!.report,
          ),
      ],
    );
  }

  PopupMenuItem<String> _buildPopupItem(
    BuildContext context,
    String value,
    IconData icon,
    String label, {
    Color? color,
  }) {
    final textColor = color ?? Theme.of(context).colorScheme.onSurface;

    return PopupMenuItem(
      value: value,
      height: 40,
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 19),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    final commentsBloc = context.read<CommentsBloc>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.lightBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? AppColors.darkNeutralSoftBorder
                : AppColors.lightNeutralSoftBorder,
            width: 0.8,
          ),
        ),
        title: Text(
          AppLocalizations.of(context)!.delete_comment_title,
          style: TextStyle(
            color: cs.onSurface,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              AppLocalizations.of(context)!.cancel,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              commentsBloc.add(
                DeleteCommentEvent(commentId: comment.id, contentId: contentId),
              );
            },
            child: Text(
              AppLocalizations.of(context)!.delete,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkDangerSoftText
                    : AppColors.lightDangerSoftText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 5. INPUT AREA (frame-locked 1:1 with OS keyboard, zero dip, no top border)
// -----------------------------------------------------------------------------
class _CommentInputArea extends StatefulWidget {
  final int contentId;
  final TextEditingController controller;
  final FocusNode focusNode;

  const _CommentInputArea({
    required this.contentId,
    required this.controller,
    required this.focusNode,
  });

  @override
  State<_CommentInputArea> createState() => _CommentInputAreaState();
}

class _CommentInputAreaState extends State<_CommentInputArea> {
  bool _isComposing = false;

  @override
  void initState() {
    super.initState();
    _isComposing = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_updateComposing);
  }

  @override
  void didUpdateWidget(covariant _CommentInputArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_updateComposing);
      widget.controller.addListener(_updateComposing);
      _updateComposing();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateComposing);
    super.dispose();
  }

  void _updateComposing() {
    final isNotEmpty = widget.controller.text.trim().isNotEmpty;
    if (_isComposing != isNotEmpty) {
      setState(() => _isComposing = isNotEmpty);
    }
  }

  void _submit() {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;

    context.read<CommentsBloc>().add(
      AddCommentEvent(contentId: widget.contentId, text: text),
    );
    widget.controller.clear();
    widget.focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    final insets = _KeyboardInsetScope.of(context);
    final keyboardInset = insets.keyboardInset.clamp(0.0, double.infinity);
    final safeBottom = insets.safeBottom.clamp(0.0, double.infinity);
    // Monotonic tracking: never drops below resting position (safeBottom + 12)
    // and rides 1:1 with the OS keyboard with zero extra animation lag.
    final bottomInset = math.max(keyboardInset + 10, safeBottom + 12);

    return ColoredBox(
      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 10, 14, bottomInset),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: AppAvatar(radius: 17, isCurrentUser: true),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppInputField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                minLines: 1,
                maxLines: 5,
                hint: AppLocalizations.of(context)!.add_comment_hint,
                radius: 22,
                size: AppInputSize.small,
                verticalPadding: 10,
              ),
            ),
            const SizedBox(width: 8),
            BlocBuilder<CommentsBloc, CommentsState>(
              buildWhen: (prev, curr) =>
                  prev.isPostingComment != curr.isPostingComment,
              builder: (context, state) {
                if (state.isPostingComment) {
                  return const SizedBox(
                    width: 40,
                    height: 40,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                    ),
                  );
                }

                final fillColor = _isComposing
                    ? (isDark
                        ? AppColors.darkPrimarySoftFill
                        : AppColors.lightPrimarySoftFill)
                    : (isDark
                        ? AppColors.darkNeutralSoftFill
                        : AppColors.lightNeutralSoftFill);
                final borderColor = _isComposing
                    ? (isDark
                        ? AppColors.darkPrimarySoftBorder
                        : AppColors.lightPrimarySoftBorder)
                    : (isDark
                        ? AppColors.darkNeutralSoftBorder
                        : AppColors.lightNeutralSoftBorder);
                final iconColor = _isComposing
                    ? (isDark
                        ? AppColors.darkPrimarySoftText
                        : AppColors.lightPrimarySoftText)
                    : cs.onSurfaceVariant.withValues(alpha: 0.45);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isComposing ? _submit : null,
                      customBorder: const CircleBorder(),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: fillColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          size: 20,
                          color: iconColor,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
