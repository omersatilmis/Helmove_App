import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:helmove/core/services/permissions_service.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/app_logger.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';

class BluetoothDevicesPage extends StatefulWidget {
  const BluetoothDevicesPage({super.key});

  @override
  State<BluetoothDevicesPage> createState() => _BluetoothDevicesPageState();
}

class _BluetoothDevicesPageState extends State<BluetoothDevicesPage> {
  bool _loading = true;
  bool _permissionDenied = false;
  bool _loadFailed = false;
  List<MediaDeviceInfo> _devices = const <MediaDeviceInfo>[];

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
      _permissionDenied = false;
    });

    try {
      final hasPermission = await _ensurePermissions();
      if (!hasPermission) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _permissionDenied = true;
          _devices = const <MediaDeviceInfo>[];
        });
        return;
      }

      final allDevices = await navigator.mediaDevices.enumerateDevices();
      final audioDevices = allDevices.where((device) {
        final kind = (device.kind ?? '').toLowerCase();
        return kind == 'audioinput' || kind == 'audiooutput';
      }).toList();

      if (!mounted) return;
      setState(() {
        _loading = false;
        _devices = audioDevices;
      });
    } catch (e) {
      AppLogger.warning('BluetoothDevicesPage: enumerateDevices failed: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<bool> _ensurePermissions() async {
    final bluetoothPermissions = Platform.isIOS
        ? <Permission>[Permission.bluetooth]
        : <Permission>[Permission.bluetoothConnect, Permission.bluetoothScan];

    final results = await <Permission>[
      Permission.microphone,
      ...bluetoothPermissions,
    ].request();

    final micGranted = _isGranted(results[Permission.microphone]);
    final btGranted = Platform.isIOS
        ? _isGranted(results[Permission.bluetooth])
        : _isGranted(results[Permission.bluetoothConnect]) &&
              _isGranted(results[Permission.bluetoothScan]);

    return micGranted && btGranted;
  }

  bool _isGranted(PermissionStatus? status) {
    if (status == null) return false;
    return status.isGranted || status.isLimited;
  }

  bool _looksLikeBluetooth(MediaDeviceInfo device) {
    final haystack = '${device.label} ${device.deviceId} ${device.groupId}'
        .toLowerCase();
    return haystack.contains('bluetooth') ||
        haystack.contains('a2dp') ||
        haystack.contains('hfp') ||
        haystack.contains('airpods') ||
        haystack.contains('buds') ||
        haystack.contains('headset');
  }

  String _kindLabel(String kind, AppLocalizations l10n) {
    final value = kind.toLowerCase();
    if (value == 'audioinput') return l10n.audioInputLabel;
    if (value == 'audiooutput') return l10n.audioOutputLabel;
    return kind;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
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
        appBar: AppBar(
          backgroundColor: bgColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leadingWidth: 64,
          leading: Center(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: AppFrostedButton(
                icon: Icons.arrow_back_ios_new_rounded,
                size: 40,
                iconSize: 20,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ),
          title: Text(
            l10n.bluetoothDevicesTitle,
            style: AppTextStyles.h3.copyWith(
              color: primaryText,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          centerTitle: true,
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AppFrostedButton(
                  icon: Icons.refresh_rounded,
                  size: 40,
                  iconSize: 20,
                  onTap: _loading
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          _loadDevices();
                        },
                ),
              ),
            ),
          ],
        ),
        body: RefreshIndicator.adaptive(
          onRefresh: _loadDevices,
          color: softText,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.paddingOf(context).bottom + 36,
            ),
            children: [
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator.adaptive()),
                )
              else if (_permissionDenied)
                _StatusCard(
                  cardBg: cardBg,
                  hairline: hairline,
                  icon: Icons.bluetooth_disabled_rounded,
                  iconColor: softText,
                  title: l10n.bluetoothPermissionRequired,
                  body: l10n.bluetoothPermissionsHint,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  buttonLabel: l10n.openAppSettings,
                  buttonFill: softFill,
                  buttonBorder: softBorder,
                  buttonText: softText,
                  onButtonTap: () {
                    HapticFeedback.selectionClick();
                    PermissionsService.openSettings();
                  },
                )
              else if (_loadFailed)
                _StatusCard(
                  cardBg: cardBg,
                  hairline: hairline,
                  icon: Icons.error_outline_rounded,
                  iconColor: isDark
                      ? AppColors.darkDangerSoftText
                      : AppColors.lightDangerSoftText,
                  title: l10n.bluetoothDevicesLoadFailed,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  buttonLabel: l10n.tryAgainButton,
                  buttonFill: softFill,
                  buttonBorder: softBorder,
                  buttonText: softText,
                  onButtonTap: () {
                    HapticFeedback.selectionClick();
                    _loadDevices();
                  },
                )
              else if (_devices.isEmpty)
                _StatusCard(
                  cardBg: cardBg,
                  hairline: hairline,
                  icon: Icons.bluetooth_searching_rounded,
                  iconColor: secondaryText,
                  title: l10n.noAudioDevicesFound,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  buttonLabel: l10n.refresh,
                  buttonFill: softFill,
                  buttonBorder: softBorder,
                  buttonText: softText,
                  onButtonTap: () {
                    HapticFeedback.selectionClick();
                    _loadDevices();
                  },
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    l10n.bluetoothDevicesTitle.toUpperCase(),
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: secondaryText,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: hairline, width: 1),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < _devices.length; i++) ...[
                        _DeviceRow(
                          device: _devices[i],
                          isDark: isDark,
                          isBt: _looksLikeBluetooth(_devices[i]),
                          label: _devices[i].label.isEmpty
                              ? l10n.unknownDevice
                              : _devices[i].label,
                          kindLabel: _kindLabel(
                            _devices[i].kind ?? 'unknown',
                            l10n,
                          ),
                        ),
                        if (i < _devices.length - 1)
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 56,
                            endIndent: 16,
                            color: hairline,
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  final MediaDeviceInfo device;
  final bool isDark;
  final bool isBt;
  final String label;
  final String kindLabel;

  const _DeviceRow({
    required this.device,
    required this.isDark,
    required this.isBt,
    required this.label,
    required this.kindLabel,
  });

  @override
  Widget build(BuildContext context) {
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final btFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final btBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final btText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final neutralFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;

    final isInput = (device.kind ?? '').toLowerCase() == 'audioinput';
    final icon = isBt
        ? Icons.bluetooth_connected_rounded
        : (isInput ? Icons.mic_rounded : Icons.volume_up_rounded);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Icon(
              icon,
              size: 21,
              color: isBt ? btText : secondaryText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.medium.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  kindLabel,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12,
                    color: secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isBt ? btFill : neutralFill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isBt ? btBorder : neutralBorder,
                width: 1,
              ),
            ),
            child: Text(
              isBt ? 'Bluetooth' : 'Audio',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isBt ? btText : secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final Color cardBg;
  final Color hairline;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? body;
  final Color primaryText;
  final Color secondaryText;
  final String buttonLabel;
  final Color buttonFill;
  final Color buttonBorder;
  final Color buttonText;
  final VoidCallback onButtonTap;

  const _StatusCard({
    required this.cardBg,
    required this.hairline,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.body,
    required this.primaryText,
    required this.secondaryText,
    required this.buttonLabel,
    required this.buttonFill,
    required this.buttonBorder,
    required this.buttonText,
    required this.onButtonTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: iconColor),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.medium.copyWith(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: primaryText,
            ),
          ),
          if (body != null && body!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 13,
                height: 1.4,
                color: secondaryText,
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 44,
            child: TextButton(
              onPressed: onButtonTap,
              style: TextButton.styleFrom(
                backgroundColor: buttonFill,
                foregroundColor: buttonText,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: StadiumBorder(
                  side: BorderSide(color: buttonBorder, width: 1),
                ),
              ),
              child: Text(
                buttonLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
