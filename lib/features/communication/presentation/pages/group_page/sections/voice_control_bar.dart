import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/features/voice_session/domain/enums/rtc_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [ODA MODELİ] Grup sürüşü ekranının alt ses kontrol barı (Apple / Swiss).
///
/// - Sese katılmadan önce: büyük Soft Tinted `999px` "Sese Katıl" kapsülü.
/// - Sesteyken: hairline çerçeveli kapsül dock içinde durum göstergesi +
///   dairesel mikrofon toggle + dairesel "Sesten Ayrıl" butonu.
///
/// Motosiklet UX: eldivenle rahat basılan büyük dokunma hedefleri.
class VoiceControlBar extends StatelessWidget {
  final bool isInVoiceChannel;
  final bool isMicOn;
  final RtcConnectionStatus rtcStatus;
  final int activeSpeakerCount;
  final VoidCallback onJoinVoice;
  final VoidCallback onLeaveVoice;
  final VoidCallback onToggleMic;

  const VoiceControlBar({
    super.key,
    required this.isInVoiceChannel,
    required this.isMicOn,
    required this.rtcStatus,
    required this.activeSpeakerCount,
    required this.onJoinVoice,
    required this.onLeaveVoice,
    required this.onToggleMic,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    const padding = EdgeInsets.fromLTRB(20, 8, 20, 6);

    if (!isInVoiceChannel) {
      return Padding(
        padding: padding,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: TextButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              onJoinVoice();
            },
            icon: const Icon(Icons.headset_mic_rounded, size: 22),
            label: Text(
              l10n.joinVoice,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              backgroundColor: isDark
                  ? AppColors.darkPrimarySoftFill
                  : AppColors.lightPrimarySoftFill,
              foregroundColor: isDark
                  ? AppColors.darkPrimarySoftText
                  : AppColors.lightPrimarySoftText,
              shape: StadiumBorder(
                side: BorderSide(
                  color: isDark
                      ? AppColors.darkPrimarySoftBorder
                      : AppColors.lightPrimarySoftBorder,
                  width: 1,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final dockBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Padding(
      padding: padding,
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: dockBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: hairline, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(child: _buildStatusPill(isDark, l10n)),
            const SizedBox(width: 8),
            _buildMicButton(isDark),
            const SizedBox(width: 8),
            _buildLeaveButton(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(bool isDark, AppLocalizations l10n) {
    const iosGreen = Color(0xFF34C759);
    final softOrange = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final softRed = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;
    final neutralText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final ({IconData icon, String label, Color color}) info = switch (rtcStatus) {
      RtcConnectionStatus.p2pConnected => (
        icon: Icons.wifi_tethering_rounded,
        label: activeSpeakerCount > 0
            ? l10n.speakingCount(activeSpeakerCount)
            : l10n.voiceConnected,
        color: iosGreen,
      ),
      RtcConnectionStatus.sfuConnected => (
        icon: Icons.cell_tower_rounded,
        label: activeSpeakerCount > 0
            ? l10n.speakingCount(activeSpeakerCount)
            : l10n.voiceConnected,
        color: iosGreen,
      ),
      RtcConnectionStatus.p2pConnecting ||
      RtcConnectionStatus.sfuConnecting => (
        icon: Icons.sync_rounded,
        label: l10n.connecting,
        color: softOrange,
      ),
      RtcConnectionStatus.reconnecting => (
        icon: Icons.sync_problem_rounded,
        label: l10n.reconnecting,
        color: softOrange,
      ),
      RtcConnectionStatus.failed => (
        icon: Icons.error_outline_rounded,
        label: l10n.connectionError,
        color: softRed,
      ),
      RtcConnectionStatus.disconnected => (
        icon: Icons.hourglass_empty_rounded,
        label: l10n.preparing,
        color: neutralText,
      ),
    };

    return Container(
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(info.icon, color: info.color, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              info.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: info.color,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMicButton(bool isDark) {
    const iosGreen = Color(0xFF34C759);
    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerBorder = isDark
        ? AppColors.darkDangerSoftBorder
        : AppColors.lightDangerSoftBorder;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;

    final bg = isMicOn
        ? iosGreen.withValues(alpha: isDark ? 0.18 : 0.12)
        : dangerFill;
    final border = isMicOn
        ? iosGreen.withValues(alpha: 0.40)
        : dangerBorder;
    final fg = isMicOn ? iosGreen : dangerText;

    return Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.lightImpact();
          onToggleMic();
        },
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 1),
          ),
          child: Icon(
            isMicOn ? Icons.mic_rounded : Icons.mic_off_rounded,
            color: fg,
            size: 22,
          ),
        ),
      ),
    );
  }

  Widget _buildLeaveButton(bool isDark) {
    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerBorder = isDark
        ? AppColors.darkDangerSoftBorder
        : AppColors.lightDangerSoftBorder;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;

    return Material(
      color: dangerFill,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.mediumImpact();
          onLeaveVoice();
        },
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: dangerBorder, width: 1),
          ),
          child: Icon(
            Icons.call_end_rounded,
            color: dangerText,
            size: 21,
          ),
        ),
      ),
    );
  }
}
