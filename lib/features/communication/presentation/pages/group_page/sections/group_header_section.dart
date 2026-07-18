import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audio_session/audio_session.dart';
import 'package:helmove/l10n/app_localizations.dart';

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
    } catch (_) {}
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
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: _buildMetaItem(
                context,
                Icons.map,
                l10n.routePrefix(widget.rideDetails?.endLocation ?? widget.data.destination ?? l10n.notAvailable),
                flexible: true,
              ),
            ),
            _buildDivider(context),
            _buildMetaItem(
              context,
              Icons.bolt,
              _getLocalizedOption(widget.rideDetails?.ridingStyle ?? widget.data.ridingStyle ?? 'Bilinmiyor', l10n),
            ),
            _buildDivider(context),
            _buildMetaItem(
              context,
              Icons.bar_chart,
              _getLocalizedOption(widget.rideDetails?.difficulty ?? 'Bilinmiyor', l10n),
            ),
            _buildDivider(context),
            _buildMetaItem(
              context,
              (widget.rideDetails?.isPrivate ?? (widget.data.privacy == "Private"))
                  ? Icons.lock
                  : Icons.public,
              (widget.rideDetails?.isPrivate ?? (widget.data.privacy == "Private"))
                  ? l10n.private
                  : l10n.public,
            ),
          ],
        ),
        if (widget.isInVoice) ...[
          const SizedBox(height: 24),
          _buildIntercomBanner(context),
        ],
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppFrostedButton(icon: Icons.arrow_back, size: 44, onTap: widget.onBack),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              widget.rideDetails?.title ?? widget.sessionDetails?.title ?? widget.data.groupName,
              style: AppTextStyles.h2.copyWith(color: colorScheme.onSurface),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.data.sessionDuration ?? "00:00",
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.circle,
                  size: 4,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                ),
                const SizedBox(width: 8),
                Text(
                  "${widget.sessionDetails?.activeParticipantCount ?? (widget.data.currentParticipants ?? 0)} / ${widget.rideDetails?.maxParticipants ?? widget.data.maxParticipants ?? 0}",
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIntercomBanner(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTurkish = Localizations.localeOf(context).languageCode == 'tr';

    // Bluetooth durumuna gore intercom aktiflik kartini ozellestir
    final Color intercomColor = _isBluetoothConnected ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    final String intercomText = _isBluetoothConnected
        ? l10n.intercomActive
        : (isTurkish ? "İnterkom Yok" : "No Intercom");
    final IconData intercomIcon = _isBluetoothConnected ? Icons.bluetooth : Icons.bluetooth_disabled;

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
      connectionColor = const Color(0xFF3B82F6);
      connectionText = widget.rtcStatus == RtcConnectionStatus.p2pConnected
          ? l10n.p2pConnected
          : l10n.p2pConnecting;
      connectionIcon = Icons.call;
    } else if (isSfu) {
      connectionColor = const Color(0xFF8B5CF6);
      connectionText = widget.rtcStatus == RtcConnectionStatus.sfuConnected
          ? l10n.sfuConnected
          : l10n.sfuConnecting;
      connectionIcon = Icons.hub;
    } else if (isReconnecting) {
      connectionColor = Colors.orange;
      connectionText = l10n.reconnectingStatus;
      connectionIcon = Icons.sync;
    } else {
      connectionColor = Colors.grey;
      connectionText = l10n.waitingStatus;
      connectionIcon = Icons.hourglass_empty;
    }

    final intercomCard = _buildIntercomStatusCard(
      color: intercomColor,
      icon: intercomIcon,
      title: intercomText,
    );
    final connectionCard = _buildIntercomStatusCard(
      color: connectionColor,
      icon: connectionIcon,
      title: connectionText,
    );

    // Her zaman yatayda yan yana yerlestir
    return Row(
      children: [
        Expanded(child: intercomCard),
        const SizedBox(width: 12),
        Expanded(child: connectionCard),
      ],
    );
  }

  Widget _buildIntercomStatusCard({
    required Color color,
    required IconData icon,
    required String title,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              title,
              style: AppTextStyles.bodyMedium.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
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
