import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_bloc.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_event.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_state.dart';
import 'package:helmove/features/content/jots/presentation/widgets/jot_card_widget.dart';
import 'package:helmove/features/interaction/presentation/widgets/comments_sheet.dart';
import 'package:helmove/l10n/app_localizations.dart';

class ProfileJotsTab extends StatefulWidget {
  final bool isOwnProfile;
  final int? viewedUserId;

  const ProfileJotsTab({
    super.key,
    required this.isOwnProfile,
    required this.viewedUserId,
  });

  @override
  State<ProfileJotsTab> createState() => _ProfileJotsTabState();
}

class _ProfileJotsTabState extends State<ProfileJotsTab>
    with AutomaticKeepAliveClientMixin {
  late JotsBloc _jotsBloc;
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _jotsBloc = sl<JotsBloc>();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadJotsForUser(widget.viewedUserId);
    });
  }

  @override
  void didUpdateWidget(covariant ProfileJotsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewedUserId != widget.viewedUserId) {
      _loadJotsForUser(widget.viewedUserId, isRefresh: true);
    }
  }

  void _loadJotsForUser(int? userId, {bool isRefresh = false}) {
    if (userId == null) return;
    _jotsBloc.add(FetchUserJotsEvent(userId: userId, isRefresh: isRefresh));
  }

  Future<void> _handleRefresh() async {
    final userId = widget.viewedUserId;
    if (userId == null) return;

    _loadJotsForUser(userId, isRefresh: true);
    try {
      await _jotsBloc.stream
          .firstWhere((state) => state.status != JotsStatus.loading)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Zaman aşımı veya bloc kapanışı durumunda yenileme göstergesini kapat.
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _jotsBloc.close();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      final currentState = _jotsBloc.state;
      if (currentState.isFetchingMore || currentState.hasReachedMax) return;
      final targetUserId = widget.viewedUserId;
      if (targetUserId != null) {
        _jotsBloc.add(FetchMoreUserJotsEvent(userId: targetUserId));
      }
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  Future<void> _openCreateJot() async {
    if (!widget.isOwnProfile) return;
    HapticFeedback.selectionClick();

    final created = await context.push<bool>('/create_jots');
    if (created == true && mounted) {
      _loadJotsForUser(widget.viewedUserId, isRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return BlocProvider.value(
      value: _jotsBloc,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: widget.isOwnProfile
            ? _SoftTintedFab(
                isDark: isDark,
                icon: Icons.edit_note_rounded,
                tooltip: l10n.jotIt,
                onTap: _openCreateJot,
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        body: BlocConsumer<JotsBloc, JotsState>(
          listenWhen: (previous, current) =>
              previous.createStatus != current.createStatus,
          listener: (context, state) {
            if (state.createStatus == JotsStatus.success) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.jotSent),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              );
            } else if (state.createStatus == JotsStatus.failure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    l10n.errorWithPrefix(
                      resolveErrorText(state.createError, l10n),
                    ),
                  ),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          },
          builder: (context, state) {
            return RefreshIndicator.adaptive(
              onRefresh: _handleRefresh,
              color: softText,
              child: CustomScrollView(
                key: const PageStorageKey('jots_tab'),
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverOverlapInjector(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                  ),
                  if ((state.status == JotsStatus.initial ||
                          state.status == JotsStatus.loading) &&
                      state.jots.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    )
                  else if (state.status == JotsStatus.failure &&
                      state.jots.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 44,
                              color: isDark
                                  ? AppColors.darkDangerSoftText
                                  : AppColors.lightDangerSoftText,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.loadingProblem,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: secondaryText,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                _loadJotsForUser(
                                  widget.viewedUserId,
                                  isRefresh: true,
                                );
                              },
                              style: TextButton.styleFrom(
                                backgroundColor: softFill,
                                foregroundColor: softText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                shape: StadiumBorder(
                                  side: BorderSide(color: softBorder, width: 1),
                                ),
                              ),
                              child: Text(
                                l10n.tryAgainButton,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (state.status == JotsStatus.success &&
                      state.jots.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 52,
                            color: secondaryText.withValues(alpha: 0.45),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.noJotsYet,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 10),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index >= state.jots.length) {
                              return state.isFetchingMore
                                  ? const Padding(
                                      padding: EdgeInsets.all(16.0),
                                      child: Center(
                                        child: CircularProgressIndicator
                                            .adaptive(),
                                      ),
                                    )
                                  : const SizedBox(height: 24);
                            }

                            final jot = state.jots[index];
                            return JotCardWidget(
                              key: ValueKey(jot.id),
                              jot: jot,
                              currentUserId: state.currentUserId,
                              onLike: () {
                                context.read<JotsBloc>().add(
                                  LikeJotEvent(jotId: jot.id),
                                );
                              },
                              onDelete: () {
                                context.read<JotsBloc>().add(
                                  DeleteJotEvent(jotId: jot.id),
                                );
                              },
                              onCommentCountDelta: (delta) {
                                context.read<JotsBloc>().add(
                                  AdjustJotCommentCountEvent(
                                    jotId: jot.id,
                                    delta: delta,
                                  ),
                                );
                              },
                              onComment: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  useRootNavigator: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (context) => CommentsSheet(
                                    contentId: jot.id,
                                    onCommentCountDelta: (delta) {
                                      _jotsBloc.add(
                                        AdjustJotCommentCountEvent(
                                          jotId: jot.id,
                                          delta: delta,
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            );
                          },
                          childCount: state.hasReachedMax
                              ? state.jots.length
                              : state.jots.length + 1,
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SoftTintedFab extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _SoftTintedFab({
    required this.isDark,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final border = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final fg = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final baseGlass = isDark
        ? AppColors.darkBackground.withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.82);

    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Material(
            color: baseGlass,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Ink(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: Border.all(color: border, width: 1.2),
                ),
                child: Icon(icon, color: fg, size: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
