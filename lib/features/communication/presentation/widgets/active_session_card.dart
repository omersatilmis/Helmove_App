import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/enums/app_feature.dart';
import '../../../../core/enums/user_tier.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/tier_limits.dart';
import '../../../../core/widgets/tier_upsell_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../voice_session/domain/entities/voice_session_entity.dart';
import '../../../voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../../voice_session/presentation/bloc/voice_session_event.dart';
import '../../../voice_session/presentation/bloc/voice_session_state.dart';
import '../../../attendance_management/domain/entities/group_role.dart';
import '../../../group_ride/presentation/models/group_ride_args.dart';
import '../../../group_ride/presentation/bloc/group_ride_bloc.dart';
import '../../../group_ride/presentation/bloc/group_ride_event.dart';
import 'active_group.dart';
import 'rider_card.dart';
import 'package:helmove/l10n/app_localizations.dart';

class ActiveSessionCard extends StatelessWidget {
  const ActiveSessionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.select<
      VoiceSessionBloc,
      ({
        int? currentUserId,
        bool isMicOn,
        VoiceSessionEntity? detailedSession,
        bool isInitialLoading,
        bool isDetailsLoading,
      })
    >(
      (bloc) {
        final s = bloc.state;
        return (
          currentUserId: s.currentUserId,
          isMicOn: s.isMicOn,
          detailedSession: s.session,
          isInitialLoading:
              s.mySessions == null && s.status == VoiceSessionStatus.loading,
          isDetailsLoading:
              s.session != null && s.session!.participants.isEmpty,
        );
      },
    );

    if (vm.isInitialLoading || vm.isDetailsLoading) {
      return const _ActiveGroupLoadingCard();
    }

    final displaySession = vm.detailedSession;
    if (displaySession == null) {
      return const _ActiveGroupEmptyCard();
    }

    final currentUserId = vm.currentUserId;
    final isMicOn = vm.isMicOn;

    final isCurrentUserActiveMember =
        currentUserId != null &&
        displaySession.participants.any(
          (p) =>
              p.userId == currentUserId &&
              (p.status == 'Joined' || p.status == 'Accepted'),
        );

    if (!isCurrentUserActiveMember) {
      return const _ActiveGroupEmptyCard();
    }

    final participants = displaySession.participants
        .where((p) => p.status == 'Joined' || p.status == 'Accepted')
        .toList();

    return ActiveGroupCard(
      groupName: displaySession.title,
      currentParticipants: participants.length,
      maxParticipants: displaySession.maxParticipants,
      destination: displaySession.destination,
      ridingStyle: displaySession.ridingStyle,
      difficulty: displaySession.difficulty,
      isActive: displaySession.isActive,
      onOpenPressed: () async {
        final args = GroupRideArgs(
          rideId: displaySession.rideId ?? 0,
          sessionId: displaySession.id,
          groupName: displaySession.title,
          maxParticipants: displaySession.maxParticipants,
          currentParticipants: participants.length,
        );
        final result = await context.push<bool>(
          '/communication/group-page',
          extra: args,
        );

        if (!context.mounted) return;
        // Optimistic left state + recentlyLeft filtresi zaten kartı anında temizler;
        // sabit 1500ms beklemeye gerek yok.
        if (result != true) {
          context.read<VoiceSessionBloc>().add(
            const GetMyVoiceSessionsEvent(force: true),
          );
        }
        context.read<GroupRideBloc>().add(
          const LoadActiveGroupRidesEvent(force: true),
        );
      },
      riderCards: participants.map((p) {
        final isConnected = p.status == 'Joined' || p.status == 'Accepted';
        final isMe = p.userId == currentUserId;

        GroupRole viewerRole = GroupRole.rider;
        if (displaySession.participants.any(
          (vp) =>
              vp.userId == currentUserId &&
              (vp.role == GroupRole.admin || vp.role == GroupRole.captain),
        )) {
          viewerRole = GroupRole.captain;
        }

        GroupRole targetRole = p.role;

        return RiderCard(
          key: ValueKey(p.userId),
          firstName: p.firstName ?? '',
          lastName: p.lastName ?? '',
          profileImageUrl: p.profileImage,
          isMicOn: isMe ? isMicOn : false,
          isSpeaking: isConnected,
          isConnected: isConnected,
          isMe: isMe,
          role: targetRole,
          viewerRole: viewerRole,
          onMicPressed: isMe
              ? () {
                  final tier =
                      context.read<AuthProvider>().currentUser?.tier ??
                      UserTier.free;
                  if (!TierLimits.canUseVoiceIntercom(tier)) {
                    TierUpsellSheet.show(
                      context,
                      requiredTier: UserTier.plus,
                      featureTitle: AppLocalizations.of(context)!.intercomPlusOnlyTitle,
                      featureDescription: AppLocalizations.of(
                        context,
                      )!.intercomPlusOnlyMessage,
                      icon: Icons.mic_none_rounded,
                      feature: AppFeature.voiceIntercom,
                    );
                    return;
                  }
                  context.read<VoiceSessionBloc>().add(
                    const ToggleMicrophoneEvent(),
                  );
                }
              : null,
          onKickUser: null,
          onMuteUser: null,
          onTransferHost: null,
        );
      }).toList(),
    );
  }
}

class _ActiveGroupLoadingCard extends StatelessWidget {
  const _ActiveGroupLoadingCard();
 
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: colorScheme.outline.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.groups_outlined,
                  size: 28,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Text(
                  l10n.activeGroupLoading,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildLoadingLine(colorScheme, width: 180),
            const SizedBox(height: 10),
            _buildLoadingLine(colorScheme, width: 140),
            const SizedBox(height: 16),
            _buildLoadingLine(colorScheme, width: double.infinity, height: 54),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingLine(
    ColorScheme colorScheme, {
    required double width,
    double height = 10,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _ActiveGroupEmptyCard extends StatelessWidget {
  const _ActiveGroupEmptyCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outline.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.groups_outlined,
            size: 48,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.noActiveGroup,
            style: AppTextStyles.bodyLarge.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              l10n.noActiveRoomSubtitle,
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
