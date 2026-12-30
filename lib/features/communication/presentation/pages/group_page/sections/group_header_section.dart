import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audio_session/audio_session.dart';
import 'package:helmove/core/utils/app_logger.dart';
import 'package:helmove/l10n/app_localizations.dart';

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/group_ride/domain/entities/group_ride_entity.dart';
import 'package:helmove/features/group_ride/presentation/models/group_ride_args.dart';
import 'package:helmove/features/voice_session/domain/entities/voice_session_entity.dart';
import 'package:helmove/features/voice_session/domain/enums/rtc_state.dart';

class GroupHeaderSection extends StatefulWidget {
  final GroupRideArgs data;
  final GroupRideEntity? rideDetails;
  final VoiceSessionEntity? sessionDetails;
  final bool isLoadingRide;
  final RtcConnectionStatus rtcStatus;

  /// [ODA MODELİ] Kullanıcı ses kanalında mı? Intercom durum banner'ı yalnızca
  /// sesteyken gösterilir; oda modunda (sese bağlı değilken) gizlenir.
  final bool isInVoice;
  final VoidCallback onBack;

  const GroupHeaderSection({
    super.key,
    required this.data,
    required this.rideDetails,
    required this.sessionDetails,
    required this.isLoadingRide,
    required this.rtcStatus,
    required this.isInVoice,
    required this.onBack,
  });

  @override
  State<GroupHeaderSection> createState() => _GroupHeaderSectionState();
}

class _GroupHeaderSectionState extends State<GroupHeaderSection> {
  bool _isBluetoothConnected = false;
  StreamSubscription? _routeSub;

  @override
  void initState() {
    super.initState();
    _initAudioSession();
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      if (!mounted) return;
      final devices = await session.getDevices();
      _checkBluetooth(devices);
      _routeSub = session.devicesChangedEventStream.listen((event) async {
        if (!mounted) return;
        final currentDevices = await session.getDevices();
        _checkBluetooth(currentDevices);
      });
    } catch (e) {
      AppLogger.warning('GroupHeaderSection audio session init failed: $e');
    }
  }

  void _checkBluetooth(Iterable<AudioDevice> devices) {
    bool found = false;
    for (final d in devices) {
      final desc = d.toString().toLowerCase();
      if (desc.contains('bluetooth') ||
          desc.contains('a2dp') ||
          desc.contains('hfp') ||
          desc.contains('headset') ||
          desc.contains('helmic') ||
          desc.contains('handsfree') ||
          desc.contains('wireless')) {
        found = true;
        break;
      }
    }
    if (_isBluetoothConnected != found) {
      setState(() {
        _isBluetoothConnected = found;
      });
    }
  }

  @override
  void dispose() {
    _routeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context, colorScheme),
        if (widget.isLoadingRide && widget.rideDetails == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6.0),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: _buildMetaItem(
                context,
                Icons.map_rounded,
                l10n.routePrefix(widget.rideDetails?.endLocation ?? widget.data.destination ?? l10n.notAvailable),
                flexible: true,
              ),
            ),
            _buildDivider(context),
            _buildMetaItem(
              context,
              Icons.bolt_rounded,
              _getLocalizedOption(widget.rideDetails?.ridingStyle ?? widget.data.ridingStyle ?? 'Bilinmiyor', l10n),
            ),
            _buildDivider(context),
            _buildMetaItem(
              context,
              Icons.bar_chart_rounded,
              _getLocalizedOption(widget.rideDetails?.difficulty ?? 'Bilinmiyor', l10n),
            ),
            _buildDivider(context),
            _buildMetaItem(
              context,
              (widget.rideDetails?.isPrivate ?? (widget.data.privacy == "Private"))
                  ? Icons.lock_rounded
                  : Icons.public_rounded,
              (widget.rideDetails?.isPrivate ?? (widget.data.privacy == "Private"))
                  ? l10n.private
                  : l10n.public,
            ),
          ],
        ),
        if (widget.isInVoice) ...[
          const SizedBox(height: 12),
          _buildIntercomBanner(context),
        ],
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final softAccent = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppFrostedButton(
          icon: Icons.arrow_back_ios_new_rounded,
          size: 38,
          iconSize: 17,
          onTap: widget.onBack,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.rideDetails?.title ?? widget.sessionDetails?.title ?? widget.data.groupName,
                style: AppTextStyles.h3.copyWith(
                  color: colorScheme.onSurface,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  height: 1.15,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkPrimarySoftFill
                      : AppColors.lightPrimarySoftFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkPrimarySoftBorder.withValues(alpha: 0.6)
                        : AppColors.lightPrimarySoftBorder.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ((widget.data.sessionDuration?.isNotEmpty ?? false) &&
                        widget.data.sessionDuration != '00:00') ...[
                      Text(
                        widget.data.sessionDuration!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: softAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: softAccent.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      "${widget.sessionDetails?.activeParticipantCount ?? (widget.data.currentParticipants ?? 0)} / ${widget.rideDetails?.maxParticipants ?? widget.data.maxParticipants ?? 0}",
                      style: AppTextStyles.bodySmall.copyWith(
                        color: softAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIntercomBanner(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color intercomColor = _isBluetoothConnected
        ? const Color(0xFF34C759)
        : (isDark ? AppColors.darkDangerSoftText : AppColors.lightDangerSoftText);
    final String intercomText = _isBluetoothConnected
        ? l10n.intercomActive
        : l10n.noIntercom;
    final IconData intercomIcon = _isBluetoothConnected
        ? Icons.bluetooth_rounded
        : Icons.bluetooth_disabled_rounded;

    final isP2P =
        widget.rtcStatus == RtcConnectionStatus.p2pConnected ||
        widget.rtcStatus == RtcConnectionStatus.p2pConnecting;
    final isSfu =
        widget.rtcStatus == RtcConnectionStatus.sfuConnected ||
        widget.rtcStatus == RtcConnectionStatus.sfuConnecting;
    final isReconnecting = widget.rtcStatus == RtcConnectionStatus.reconnecting;

    final Color connectionColor;
    final String connectionText;
    final IconData connectionIcon;

    if (isP2P) {
      connectionColor = const Color(0xFF0A84FF);
      connectionText = widget.rtcStatus == RtcConnectionStatus.p2pConnected
          ? l10n.p2pConnected
          : l10n.p2pConnecting;
      connectionIcon = Icons.call_rounded;
    } else if (isSfu) {
      connectionColor = const Color(0xFFBF5AF2);
      connectionText = widget.rtcStatus == RtcConnectionStatus.sfuConnected
          ? l10n.sfuConnected
          : l10n.sfuConnecting;
      connectionIcon = Icons.hub_rounded;
    } else if (isReconnecting) {
      connectionColor = isDark
          ? AppColors.darkPrimarySoftText
          : AppColors.lightPrimarySoftText;
      connectionText = l10n.reconnectingStatus;
      connectionIcon = Icons.sync_rounded;
    } else {
      connectionColor = isDark
          ? AppColors.darkTextSecondary
          : AppColors.lightTextSecondary;
      connectionText = l10n.waitingStatus;
      connectionIcon = Icons.hourglass_empty_rounded;
    }

    return Row(
      children: [
        Expanded(
          child: _buildIntercomStatusCard(
            color: intercomColor,
            icon: intercomIcon,
            title: intercomText,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildIntercomStatusCard(
            color: connectionColor,
            icon: connectionIcon,
            title: connectionText,
            isDark: isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildIntercomStatusCard({
    required Color color,
    required IconData icon,
    required String title,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.34 : 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              title,
              style: AppTextStyles.bodySmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaItem(
    BuildContext context,
    IconData icon,
    String text, {
    bool flexible = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textWidget = Text(
      text,
      maxLines: 1,
      overflow: flexible ? TextOverflow.ellipsis : TextOverflow.clip,
      style: AppTextStyles.bodySmall.copyWith(
        color: colorScheme.onSurfaceVariant,
        fontSize: 11,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        flexible ? Flexible(child: textWidget) : textWidget,
      ],
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
        shape: BoxShape.circle,
      ),
    );
  }

  String _getLocalizedOption(String option, AppLocalizations l10n) {
    switch (option) {
      case 'Sakin':
        return l10n.chill;
      case 'Tour':
        return l10n.tour;
      case 'Viraj':
        return l10n.fast;
      case 'Sehir':
        return l10n.city;
      case 'Beginner':
        return l10n.beginner;
      case 'Intermediate':
        return l10n.intermediate;
      case 'Advanced':
        return l10n.advanced;
      case 'Expert':
        return l10n.expert;
      case 'Bilinmiyor':
        return l10n.notAvailable;
      default:
        return option;
      }
    }
}
