import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../../domain/entities/route_comment_entity.dart';
import '../../domain/repositories/routes_repository.dart';

/// [Rotalar] Paylaşılan rota yorumları — detay sayfasındaki "Yorum"
/// butonundan açılır. Listeler, ekler, kendi yorumunu (veya rota sahibiyse
/// herhangi bir yorumu) siler. Sayı değiştikçe [onCountChanged] çağrılır ki
/// detay sayfasındaki commentCount senkron kalsın.
class RouteCommentsSheet {
  static Future<void> show(
    BuildContext context, {
    required int routeId,
    required int routeOwnerId,
    required int? myUserId,
    required ValueChanged<int> onCountChanged,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Branch Navigator'da açılırsa sheet alt navigasyon barının arkasında
      // kalır (extendBody: true) — her zaman root'ta aç.
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) => _RouteCommentsSheetBody(
        routeId: routeId,
        routeOwnerId: routeOwnerId,
        myUserId: myUserId,
        onCountChanged: onCountChanged,
      ),
    );
  }
}

class _RouteCommentsSheetBody extends StatefulWidget {
  final int routeId;
  final int routeOwnerId;
  final int? myUserId;
  final ValueChanged<int> onCountChanged;

  const _RouteCommentsSheetBody({
    required this.routeId,
    required this.routeOwnerId,
    required this.myUserId,
    required this.onCountChanged,
  });

  @override
  State<_RouteCommentsSheetBody> createState() =>
      _RouteCommentsSheetBodyState();
}

class _RouteCommentsSheetBodyState extends State<_RouteCommentsSheetBody> {
  final _repository = sl<RoutesRepository>();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  final List<RouteCommentEntity> _comments = [];
  int _total = 0;
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scrollController.position.extentAfter < 200) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await _repository.getComments(widget.routeId, page: 1);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (page) {
        setState(() {
          _loading = false;
          _comments
            ..clear()
            ..addAll(page.items);
          _total = page.total;
          _page = 1;
          _hasMore = page.hasMore;
        });
        widget.onCountChanged(page.total);
      },
    );
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    final result =
        await _repository.getComments(widget.routeId, page: _page + 1);
    if (!mounted) return;
    result.fold(
      (_) => setState(() => _loadingMore = false),
      (page) => setState(() {
        _loadingMore = false;
        _comments.addAll(page.items);
        _total = page.total;
        _page += 1;
        _hasMore = page.hasMore;
      }),
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final result = await _repository.addComment(widget.routeId, text);
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      },
      (comment) {
        setState(() {
          _sending = false;
          _comments.insert(0, comment);
          _total += 1;
        });
        _controller.clear();
        widget.onCountChanged(_total);
      },
    );
  }

  bool _canDelete(RouteCommentEntity comment) {
    final me = widget.myUserId;
    if (me == null) return false;
    return comment.user.id == me || widget.routeOwnerId == me;
  }

  Future<void> _confirmDelete(RouteCommentEntity comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.deleteCommentTitle),
        content: Text(AppLocalizations.of(context)!.deleteCommentMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.giveUp),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(AppLocalizations.of(context)!.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await _repository.deleteComment(widget.routeId, comment.id);
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      ),
      (_) {
        setState(() {
          _comments.removeWhere((c) => c.id == comment.id);
          _total = _total > 0 ? _total - 1 : 0;
        });
        widget.onCountChanged(_total);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final media = MediaQuery.of(context);

    final keyboardInset = media.viewInsets.bottom.clamp(0.0, double.infinity);
    final viewPaddingBottom = media.viewPadding.bottom.clamp(0.0, double.infinity);

    return Padding(
      // Klavye açılınca giriş alanı görünür kalsın.
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        height: media.size.height * 0.7,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'Yorumlar',
                    style: AppTextStyles.h3.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_total > 0)
                    Text(
                      '$_total',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: _buildList(colorScheme)),
            _buildInputBar(colorScheme, keyboardInset, viewPaddingBottom),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ColorScheme colorScheme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(AppLocalizations.of(context)!.retry),
            ),
          ],
        ),
      );
    }
    if (_comments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mode_comment_outlined,
              size: 44,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 10),
            Text(
              AppLocalizations.of(context)!.noCommentsYetPrompt,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      itemCount: _comments.length + (_loadingMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        if (index >= _comments.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        return _CommentTile(
          comment: _comments[index],
          canDelete: _canDelete(_comments[index]),
          onDelete: () => _confirmDelete(_comments[index]),
        );
      },
    );
  }

  Widget _buildInputBar(
    ColorScheme colorScheme,
    double keyboardInset,
    double viewPaddingBottom,
  ) {
    final bottomPadding =
        math.max(0.0, viewPaddingBottom - keyboardInset) + 10;

    return ColoredBox(
      color: colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 10, bottomPadding),
        child: Row(
          children: [
            Expanded(
              child: AppInputField(
                controller: _controller,
                size: AppInputSize.small,
                hint: AppLocalizations.of(context)!.writeCommentHint,
                minLines: 1,
                maxLines: 4,
                inputFormatters: [LengthLimitingTextInputFormatter(500)],
                onFieldSubmitted: (_) => _send(),
                verticalPadding: 10,
              ),
            ),
            const SizedBox(width: 8),
            _sending
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    onPressed: _send,
                    icon: Icon(
                      Icons.send_rounded,
                      color: colorScheme.primary,
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final RouteCommentEntity comment;
  final bool canDelete;
  final VoidCallback onDelete;

  const _CommentTile({
    required this.comment,
    required this.canDelete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final avatar = comment.user.avatarUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipOval(
          child: SizedBox(
            width: 36,
            height: 36,
            child: hasAvatar
                ? CachedNetworkImage(
                    imageUrl: avatar.toAbsoluteImageUrl(),
                    fit: BoxFit.cover,
                    memCacheWidth: 108,
                    memCacheHeight: 108,
                    placeholder: (_, _) => ColoredBox(
                      color: colorScheme.primary.withValues(alpha: 0.15),
                      child: Icon(
                        Icons.person_rounded,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                    ),
                    errorWidget: (_, _, _) => ColoredBox(
                      color: colorScheme.primary.withValues(alpha: 0.15),
                      child: Icon(
                        Icons.person_rounded,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                    ),
                  )
                : ColoredBox(
                    color: colorScheme.primary.withValues(alpha: 0.15),
                    child: Icon(
                      Icons.person_rounded,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      comment.user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    timeago.format(
                      comment.createdAt,
                      locale: Localizations.localeOf(context).languageCode,
                    ),
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                comment.text,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        if (canDelete)
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
      ],
    );
  }
}
