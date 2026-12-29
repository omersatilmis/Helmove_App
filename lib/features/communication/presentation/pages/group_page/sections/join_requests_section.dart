import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:helmove/core/di/injection_container.dart' as di;
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/features/attendance_management/domain/entities/participant_entity.dart';
import 'package:helmove/features/group_ride/presentation/bloc/ride_detail/ride_detail_bloc.dart';
import 'package:helmove/features/group_ride/presentation/bloc/ride_detail/ride_detail_event.dart';
import 'package:helmove/features/group_ride/presentation/bloc/ride_detail/ride_detail_state.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:helmove/features/group_ride/presentation/ride_detail_feedback_l10n.dart';

/// [Grup Sürüşü] Bekleyen katılım isteklerini gösteren küçük sayı rozeti.
///
/// Katılımcı başlığındaki frosted butonların yanında yer kaplamadan durur;
/// üzerinde bekleyen istek sayısı yazar. Tıklanınca modal bottom sheet açılır ve
/// istekler oradan onaylanır/reddedilir. İstek yokken de tıklanabilir ("Henüz
/// katılım isteği yok").
///
/// Kendi içinde scoped bir [RideDetailBloc] kurar (katılımcı listesi + onay/ret)
/// → group-page'in mevcut bloc'larına dokunmaz. Sadece organizatöre gösterilir
/// (çağıran taraf kontrol eder; bloc da [RideDetailState.isOrganizer] türetir).
class JoinRequestsBadge extends StatelessWidget {
  final int rideId;
  final double size;

  const JoinRequestsBadge({super.key, required this.rideId, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RideDetailBloc>(
      create: (_) =>
          di.sl<RideDetailBloc>()..add(RideDetailRequested(rideId)),
      child: _BadgeButton(size: size),
    );
  }
}

class _BadgeButton extends StatelessWidget {
  final double size;
  const _BadgeButton({required this.size});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RideDetailBloc, RideDetailState>(
      listenWhen: (p, c) => c.hasFeedback && p.feedbackSeq != c.feedbackSeq,
      listener: (context, state) {
        final text = state.feedbackText(AppLocalizations.of(context)!);
        if (text == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(text),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: state.feedbackIsError
                  ? const Color(0xFF472020)
                  : const Color(0xFF1F3D2B),
            ),
          );
      },
      builder: (context, state) {
        final count = state.pendingParticipants.length;
        return _FrostedCountButton(
          count: count,
          size: size,
          highlight: count > 0,
          onTap: () {
            HapticFeedback.selectionClick();
            _openSheet(context, context.read<RideDetailBloc>());
          },
        );
      },
    );
  }

  void _openSheet(BuildContext context, RideDetailBloc bloc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: isDark ? AppColors.darkSurface : const Color(0xFFF6F6F8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: const _JoinRequestsSheet(),
      ),
    );
  }
}

/// İçinde sayı yazan, diğer başlık butonlarıyla aynı buzlu cam stilinde yuvarlak
/// buton. [highlight] (bekleyen istek var) primary vurgusu verir.
class _FrostedCountButton extends StatelessWidget {
  final int count;
  final double size;
  final bool highlight;
  final VoidCallback onTap;

  const _FrostedCountButton({
    required this.count,
    required this.size,
    required this.highlight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final baseColor = highlight
        ? (isDark
              ? AppColors.darkPrimarySoftFill
              : AppColors.lightPrimarySoftFill)
        : (isDark
              ? AppColors.darkSurface.withValues(alpha: 0.72)
              : Colors.white.withValues(alpha: 0.72));
    final borderColor = highlight
        ? (isDark
              ? AppColors.darkPrimarySoftBorder
              : AppColors.lightPrimarySoftBorder)
        : (isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08));
    final textColor = highlight
        ? (isDark
              ? AppColors.darkPrimarySoftText
              : AppColors.lightPrimarySoftText)
        : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);

    return Tooltip(
      message: l10n.joinRequests,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: baseColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 1),
              ),
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Center(
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal içeriği: bekleyen istek listesi + onay/ret (veya boş durum).
class _JoinRequestsSheet extends StatelessWidget {
  const _JoinRequestsSheet();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final cardBg = isDark ? AppColors.darkSurfaceContainer : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accentText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return BlocBuilder<RideDetailBloc, RideDetailState>(
      builder: (context, state) {
        final pending = state.pendingParticipants;
        final loading =
            state.status == RideDetailStatus.loading && state.ride == null;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Icon(
                      Icons.how_to_reg_rounded,
                      size: 21,
                      color: accentText,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        l10n.joinRequestsWithCount(pending.length),
                        style: AppTextStyles.h3.copyWith(
                          color: primaryText,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.25,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  )
                else if (pending.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: hairline, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.inbox_rounded,
                          size: 20,
                          color: secondaryText,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.noJoinRequestsYet,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: hairline, width: 1),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        itemCount: pending.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          indent: 48,
                          color: hairline,
                        ),
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: _RequestTile(
                            participant: pending[i],
                            busy: state.actionInProgress,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RequestTile extends StatelessWidget {
  final ParticipantEntity participant;
  final bool busy;

  const _RequestTile({required this.participant, required this.busy});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final name = _participantName(participant);
    final avatar = participant.profileImageUrl;
    final hasAvatar = avatar != null && avatar.isNotEmpty;
    final message = participant.joinMessage?.trim();

    const iosGreen = Color(0xFF34C759);
    final softOrangeFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softOrangeText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final initialsWidget = Container(
      color: softOrangeFill,
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: softOrangeText,
        ),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipOval(
          child: SizedBox(
            width: 38,
            height: 38,
            child: hasAvatar
                ? CachedNetworkImage(
                    imageUrl: avatar.toAbsoluteImageUrl(),
                    fit: BoxFit.cover,
                    memCacheWidth: 114,
                    memCacheHeight: 114,
                    placeholder: (_, _) => initialsWidget,
                    errorWidget: (_, _, _) => initialsWidget,
                  )
                : initialsWidget,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (message != null && message.isNotEmpty)
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: secondaryText,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _RoundAction(
          tooltip: l10n.approveAction,
          icon: Icons.check_rounded,
          bg: iosGreen.withValues(alpha: isDark ? 0.18 : 0.12),
          fg: iosGreen,
          onTap: busy
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  context
                      .read<RideDetailBloc>()
                      .add(ParticipantApproved(participant.userId));
                },
        ),
        const SizedBox(width: 8),
        _RoundAction(
          tooltip: l10n.reject,
          icon: Icons.close_rounded,
          bg: dangerFill,
          fg: dangerText,
          onTap: busy
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  context
                      .read<RideDetailBloc>()
                      .add(ParticipantRejected(participant.userId));
                },
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback? onTap;

  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onTap == null ? bg.withValues(alpha: 0.4) : bg,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 19, color: fg),
          ),
        ),
      ),
    );
  }
}

String _participantName(ParticipantEntity p) {
  final full = '${p.firstName ?? ''} ${p.lastName ?? ''}'.trim();
  if (full.isNotEmpty) return full;
  return p.username;
}

String _initials(String? name) {
  if (name == null || name.trim().isEmpty) return '?';
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return (parts.first.characters.first + parts.last.characters.first)
      .toUpperCase();
}
