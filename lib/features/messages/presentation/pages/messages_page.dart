import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/unread_count_badge.dart';
import 'package:helmove/features/friendship/presentation/pages/pick_friend_page.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../bloc/conversations/conversations_bloc.dart';
import '../bloc/conversations/conversations_event.dart';
import '../bloc/conversations/conversations_state.dart';
import 'call_page.dart';
import 'chat_page.dart';

class ConversationsPage extends StatelessWidget {
  const ConversationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ConversationsBloc>()..add(LoadConversations()),
      child: const ConversationsView(),
    );
  }
}

class ConversationsView extends StatefulWidget {
  const ConversationsView({super.key});

  @override
  State<ConversationsView> createState() => _ConversationsViewState();
}

class _ConversationsViewState extends State<ConversationsView> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ValueNotifier<bool> _hasText = ValueNotifier(false);
  bool _isSearchMode = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final query = _searchController.text;
    final notEmpty = query.isNotEmpty;
    if (_hasText.value != notEmpty) _hasText.value = notEmpty;

    if (query != _searchQuery) {
      _searchQuery = query;
      context.read<ConversationsBloc>().add(SearchConversationsEvent(query));
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _hasText.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    final nextMode = !_isSearchMode;
    setState(() {
      _isSearchMode = nextMode;
    });
    if (!nextMode) {
      _searchFocusNode.unfocus();
      _searchController.clear();
      _searchQuery = '';
      context.read<ConversationsBloc>().add(const SearchConversationsEvent(''));
    } else {
      // İlk frame'de input monte edildikten sonra fokus ver — klavye takılmaz.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isSearchMode) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  Future<void> _openNewMessageFlow() async {
    HapticFeedback.selectionClick();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PickFriendPage()),
    );
    if (!mounted) return;
    context.read<ConversationsBloc>().add(RefreshConversations());
  }

  String _formatDate(DateTime? date, BuildContext context) {
    if (date == null) return '';
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays == 0) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return l10n.yesterday;
    } else {
      return '${date.day}/${date.month}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final surfaceBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        // Klavye açılırken tüm liste ve kartların yeniden çizilip FPS düşürmesini önler.
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: bgColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleSpacing: 16,
          title: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _isSearchMode
                ? Container(
                    key: const ValueKey('chat_search_capsule'),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: surfaceBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: hairline, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: secondaryText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            textInputAction: TextInputAction.search,
                            cursorColor: softText,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontSize: 14.5,
                              color: primaryText,
                            ),
                            decoration: InputDecoration(
                              hintText: l10n.searchChatHint,
                              hintStyle: AppTextStyles.bodyMedium.copyWith(
                                fontSize: 14,
                                color: secondaryText.withValues(alpha: 0.7),
                              ),
                              filled: false,
                              isCollapsed: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                            ),
                          ),
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: _hasText,
                          builder: (context, hasText, _) {
                            if (!hasText) return const SizedBox.shrink();
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _searchController.clear();
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: Icon(
                                  Icons.cancel_rounded,
                                  size: 17,
                                  color: secondaryText.withValues(alpha: 0.75),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  )
                : Align(
                    key: const ValueKey('chat_title'),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.chatsTitle,
                      style: AppTextStyles.h1.copyWith(
                        fontSize: 28,
                        color: primaryText,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isSearchMode ? Icons.close_rounded : Icons.search_rounded,
                color: _isSearchMode ? secondaryText : primaryText,
                size: 22,
              ),
              onPressed: _toggleSearch,
            ),
            if (AppFeatureFlags.showMoreButton)
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz_rounded, color: primaryText),
                color: surfaceBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: hairline, width: 1),
                ),
                onSelected: (value) {
                  if (value == 'new_message') {
                    _openNewMessageFlow();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'new_message',
                    child: Text(
                      l10n.newMessageCreate,
                      style: AppTextStyles.medium.copyWith(color: primaryText),
                    ),
                  ),
                ],
              ),
            const SizedBox(width: 4),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1.0),
            child: Divider(height: 1, thickness: 1, color: hairline),
          ),
        ),
        floatingActionButton: _SoftMessageFab(
          isDark: isDark,
          onTap: _openNewMessageFlow,
        ),
        body: RefreshIndicator.adaptive(
          color: softText,
          onRefresh: () async {
            context.read<ConversationsBloc>().add(RefreshConversations());
          },
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              BlocBuilder<ConversationsBloc, ConversationsState>(
                builder: (context, state) {
                  if (state is ConversationsLoading) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 64),
                        child: Center(
                          child: CircularProgressIndicator.adaptive(),
                        ),
                      ),
                    );
                  } else if (state is ConversationsLoaded) {
                    final filteredConversations = state.filteredConversations;

                    if (state.conversations.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
                          child: _EmptyConversationsCard(
                            surfaceBg: surfaceBg,
                            hairline: hairline,
                            iconBg: softFill,
                            iconBorder: softBorder,
                            iconColor: softText,
                            icon: Icons.chat_bubble_outline_rounded,
                            title: l10n.noMessagesYet,
                            subtitle: l10n.startChattingPrompt,
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                      );
                    }

                    if (filteredConversations.isEmpty &&
                        _searchQuery.trim().isNotEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
                          child: _EmptyConversationsCard(
                            surfaceBg: surfaceBg,
                            hairline: hairline,
                            iconBg: isDark
                                ? AppColors.darkNeutralSoftFill
                                : AppColors.lightNeutralSoftFill,
                            iconBorder: isDark
                                ? AppColors.darkNeutralSoftBorder
                                : AppColors.lightNeutralSoftBorder,
                            iconColor: secondaryText,
                            icon: Icons.search_off_rounded,
                            title: l10n.noResultsFound,
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          decoration: BoxDecoration(
                            color: surfaceBg,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: hairline, width: 1),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (
                                var i = 0;
                                i < filteredConversations.length;
                                i++
                              ) ...[
                                _ConversationRow(
                                  conversation: filteredConversations[i],
                                  isDark: isDark,
                                  surfaceBg: surfaceBg,
                                  primaryText: primaryText,
                                  secondaryText: secondaryText,
                                  softText: softText,
                                  softFill: softFill,
                                  colorScheme: colorScheme,
                                  formattedDate: _formatDate(
                                    filteredConversations[i]
                                        .lastMessage
                                        ?.sentAt,
                                    context,
                                  ),
                                  onTap: () {
                                    final conversation =
                                        filteredConversations[i];
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ChatPage(
                                          otherUserId: conversation.userId,
                                          firstName:
                                              conversation.firstName ?? '',
                                          lastName: conversation.lastName ?? '',
                                          username: conversation.username,
                                          profileImageUrl:
                                              conversation.profilePictureUrl,
                                          initialIsOnline:
                                              conversation.isOnline,
                                          initialLastSeen:
                                              conversation.lastSeen,
                                        ),
                                      ),
                                    ).then((_) {
                                      if (context.mounted) {
                                        context.read<ConversationsBloc>().add(
                                          RefreshConversations(),
                                        );
                                      }
                                    });
                                  },
                                  onCallTap: () {
                                    final conversation =
                                        filteredConversations[i];
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CallPage(
                                          targetUserId: conversation.userId,
                                          targetDisplayName:
                                              conversation.firstName != null &&
                                                  conversation.lastName != null
                                              ? '${conversation.firstName} ${conversation.lastName}'
                                              : conversation.username,
                                          targetProfileImageUrl:
                                              conversation.profilePictureUrl,
                                          isOutgoing: true,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                if (i < filteredConversations.length - 1)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    indent: 78,
                                    endIndent: 16,
                                    color: hairline,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  } else if (state is ConversationsError) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
                        child: _EmptyConversationsCard(
                          surfaceBg: surfaceBg,
                          hairline: hairline,
                          iconBg: isDark
                              ? AppColors.darkDangerSoftFill
                              : AppColors.lightDangerSoftFill,
                          iconBorder: isDark
                              ? AppColors.darkDangerSoftBorder
                              : AppColors.lightDangerSoftBorder,
                          iconColor: isDark
                              ? AppColors.darkDangerSoftText
                              : AppColors.lightDangerSoftText,
                          icon: Icons.error_outline_rounded,
                          title: state.message,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        ),
                      ),
                    );
                  }
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                },
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.paddingOf(context).bottom + 100,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationRow extends StatelessWidget {
  final dynamic conversation;
  final bool isDark;
  final Color surfaceBg;
  final Color primaryText;
  final Color secondaryText;
  final Color softText;
  final Color softFill;
  final ColorScheme colorScheme;
  final String formattedDate;
  final VoidCallback onTap;
  final VoidCallback onCallTap;

  const _ConversationRow({
    required this.conversation,
    required this.isDark,
    required this.surfaceBg,
    required this.primaryText,
    required this.secondaryText,
    required this.softText,
    required this.softFill,
    required this.colorScheme,
    required this.formattedDate,
    required this.onTap,
    required this.onCallTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isUnread = conversation.unreadCount > 0;
    final String displayName =
        conversation.firstName != null && conversation.lastName != null
        ? '${conversation.firstName} ${conversation.lastName}'
        : conversation.username;
    final String initial =
        (conversation.username.isNotEmpty ? conversation.username[0] : '?')
            .toUpperCase();

    final fallback = ColoredBox(
      color: softFill,
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontFamily: 'Urbanist',
            color: softText,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Stack(
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child:
                          conversation.profilePictureUrl != null &&
                              conversation.profilePictureUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: conversation.profilePictureUrl!,
                              fit: BoxFit.cover,
                              memCacheWidth: 156,
                              memCacheHeight: 156,
                              placeholder: (_, _) => fallback,
                              errorWidget: (_, _, _) => fallback,
                            )
                          : fallback,
                    ),
                  ),
                  if (conversation.isOnline)
                    Positioned(
                      right: 1,
                      bottom: 1,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: const Color(0xFF34C759),
                          shape: BoxShape.circle,
                          border: Border.all(color: surfaceBg, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.medium.copyWith(
                              fontSize: 15.5,
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                        ),
                        if (formattedDate.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            formattedDate,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 12,
                              color: isUnread ? softText : secondaryText,
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.lastMessage?.content ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 13,
                              fontWeight: isUnread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isUnread
                                  ? primaryText.withValues(alpha: 0.9)
                                  : secondaryText,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 6),
                          UnreadCountBadge.message(
                            count: conversation.unreadCount,
                            scheme: colorScheme,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(Icons.call_outlined, color: softText, size: 21),
                onPressed: onCallTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyConversationsCard extends StatelessWidget {
  final Color surfaceBg;
  final Color hairline;
  final Color iconBg;
  final Color iconBorder;
  final Color iconColor;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color primaryText;
  final Color secondaryText;

  const _EmptyConversationsCard({
    required this.surfaceBg,
    required this.hairline,
    required this.iconBg,
    required this.iconBorder,
    required this.iconColor,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
              border: Border.all(color: iconBorder, width: 1),
            ),
            child: Icon(icon, size: 27, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.medium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: primaryText,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 13.5,
                height: 1.4,
                color: secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SoftMessageFab extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _SoftMessageFab({required this.isDark, required this.onTap});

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
        : Colors.white.withValues(alpha: 0.84);

    return ClipOval(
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
              child: Icon(Icons.add_comment_rounded, color: fg, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}
