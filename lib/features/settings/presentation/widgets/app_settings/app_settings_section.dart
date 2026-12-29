import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:helmove/core/config/app_feature_flags.dart';
import 'package:helmove/core/services/audio_orchestrator_service.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/app_logger.dart';
import 'package:helmove/features/settings/data/models/audio_settings_model.dart';
import 'package:helmove/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:helmove/features/settings/presentation/bloc/settings_event.dart';
import 'package:helmove/features/settings/presentation/bloc/settings_state.dart';
import 'package:helmove/features/settings/presentation/pages/bluetooth_devices_page.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/helper_widgets.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_section_header.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsSection extends StatefulWidget {
  const AppSettingsSection({super.key});

  @override
  State<AppSettingsSection> createState() => _AppSettingsSectionState();
}

class _AppSettingsSectionState extends State<AppSettingsSection> {
  bool _noiseCancellation = false;
  bool _voiceNavigation = true;

  String _distanceUnit = "";
  String _tempUnit = "";
  String _mapType = "";
  bool _trafficEnabled = false;

  AudioMixingMode _musicMode = AudioMixingMode.auto;
  // ignore: unused_field
  bool _preferWiredMic = false;

  bool _settingsLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = AppLocalizations.of(context);
    if (l10n != null && mounted) {
      if (_distanceUnit.isEmpty) _distanceUnit = l10n.kilometer;
      if (_tempUnit.isEmpty) _tempUnit = l10n.celsius;
      if (_mapType.isEmpty) _mapType = l10n.normal;
    }
    if (!_settingsLoaded) {
      _settingsLoaded = true;
      _loadSavedSettings();
      context.read<SettingsBloc>().add(const LoadAudioSettingsEvent());
    }
  }

  Future<void> _loadSavedSettings() async {
    try {
      final l10n = AppLocalizations.of(context);
      if (l10n == null) return;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;

      final savedMusicMode = prefs.getString('audio_mixing_mode');
      final savedWiredMic = prefs.getBool('prefer_wired_mic');
      final savedNoise = prefs.getBool('audio_noise_suppression');
      final savedVoiceNav = prefs.getBool('voice_navigation_enabled');

      if (mounted) {
        setState(() {
          if (savedMusicMode != null) {
            _musicMode = AudioMixingMode.values.firstWhere(
              (e) => e.name == savedMusicMode,
              orElse: () => AudioMixingMode.auto,
            );
          }
          if (savedWiredMic != null) _preferWiredMic = savedWiredMic;
          if (savedNoise != null) _noiseCancellation = savedNoise;
          if (savedVoiceNav != null) _voiceNavigation = savedVoiceNav;
        });
      }
    } catch (e) {
      AppLogger.warning('AppSettingsSection: failed loading audio prefs: $e');
    }
  }

  void _applyAudioSettingsFromBloc(AudioSettingsModel settings) {
    if (!mounted) return;
    setState(() {
      if (settings.noiseCancellationEnabled != null) {
        _noiseCancellation = settings.noiseCancellationEnabled!;
      }
      if (settings.voiceNavigationEnabled != null) {
        _voiceNavigation = settings.voiceNavigationEnabled!;
      }
    });
  }

  Future<void> _updateMusicMode(AudioMixingMode mode) async {
    HapticFeedback.selectionClick();
    setState(() => _musicMode = mode);
    if (GetIt.I.isRegistered<AudioOrchestratorService>()) {
      await GetIt.I<AudioOrchestratorService>().setAudioMixingMode(mode);
    }
  }

  void _onNoiseChanged(bool val) {
    setState(() => _noiseCancellation = val);
    context.read<SettingsBloc>().add(
      UpdateAudioEvent(AudioSettingsModel(noiseCancellationEnabled: val)),
    );
  }

  void _onVoiceNavChanged(bool val) {
    setState(() => _voiceNavigation = val);
    context.read<SettingsBloc>().add(
      UpdateAudioEvent(AudioSettingsModel(voiceNavigationEnabled: val)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return const SizedBox.shrink();

    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return BlocListener<SettingsBloc, SettingsState>(
      listenWhen: (prev, curr) => curr.audioSettings != prev.audioSettings,
      listener: (context, state) {
        if (state.audioSettings != null) {
          _applyAudioSettingsFromBloc(state.audioSettings!);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(title: l10n.appSettings),

          if (AppFeatureFlags.showMeasurementUnits)
            SettingsExpansionTile(
              icon: Icons.straighten_rounded,
              title: l10n.measurementUnits,
              children: [
                SettingsActionTile(
                  title: l10n.distance,
                  value: _distanceUnit,
                  icon: Icons.directions_car_rounded,
                  onTap: () => showSettingsBottomSheet(
                    context,
                    l10n.distanceUnit,
                    [l10n.kilometer, l10n.mile],
                    (val) {
                      setState(() => _distanceUnit = val);
                      context.read<SettingsBloc>().add(
                        const UpdateUnitsEvent(),
                      );
                    },
                  ),
                ),
                SettingsActionTile(
                  title: l10n.temperature,
                  value: _tempUnit,
                  icon: Icons.thermostat_rounded,
                  onTap: () => showSettingsBottomSheet(
                    context,
                    l10n.tempUnit,
                    [l10n.celsius, l10n.fahrenheit],
                    (val) {
                      setState(() => _tempUnit = val);
                      context.read<SettingsBloc>().add(
                        const UpdateUnitsEvent(),
                      );
                    },
                  ),
                ),
              ],
            ),

          if (AppFeatureFlags.showMapSettings)
            SettingsExpansionTile(
              icon: Icons.map_outlined,
              title: l10n.mapSettings,
              children: [
                SettingsActionTile(
                  title: l10n.mapType,
                  value: _mapType,
                  icon: Icons.layers_outlined,
                  onTap: () => showSettingsBottomSheet(
                    context,
                    l10n.mapType,
                    [l10n.normal, l10n.satellite, l10n.terrain, l10n.hybrid],
                    (val) {
                      setState(() => _mapType = val);
                      context.read<SettingsBloc>().add(const UpdateMapEvent());
                    },
                  ),
                ),
                SettingsSwitchTile(
                  title: l10n.trafficInfo,
                  subtitle: l10n.showTrafficDensity,
                  value: _trafficEnabled,
                  onChanged: (val) {
                    setState(() => _trafficEnabled = val);
                    context.read<SettingsBloc>().add(const UpdateMapEvent());
                  },
                ),
              ],
            ),

          // SES & MEDYA — Apple / Swiss revizyon
          SettingsExpansionTile(
            icon: Icons.volume_up_rounded,
            title: l10n.audioMedia,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        l10n.backgroundMusic.toUpperCase(),
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: secondaryText,
                        ),
                      ),
                    ),
                    _MusicModeOption(
                      isDark: isDark,
                      icon: Icons.auto_awesome_rounded,
                      title: l10n.automatic,
                      subtitle: l10n.dimWhileTalking,
                      isSelected: _musicMode == AudioMixingMode.auto,
                      onTap: () => _updateMusicMode(AudioMixingMode.auto),
                    ),
                    const SizedBox(height: 6),
                    _MusicModeOption(
                      isDark: isDark,
                      icon: Icons.graphic_eq_rounded,
                      title: l10n.on,
                      subtitle: l10n.musicAlwaysDimmed,
                      isSelected: _musicMode == AudioMixingMode.always,
                      onTap: () => _updateMusicMode(AudioMixingMode.always),
                    ),
                    const SizedBox(height: 6),
                    _MusicModeOption(
                      isDark: isDark,
                      icon: Icons.music_off_rounded,
                      title: l10n.off,
                      subtitle: l10n.noChangeInMusic,
                      isSelected: _musicMode == AudioMixingMode.off,
                      onTap: () => _updateMusicMode(AudioMixingMode.off),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Divider(height: 1, thickness: 1, color: hairline),
              ),
              SettingsSwitchTile(
                title: l10n.noiseCancellation,
                subtitle: l10n.reduceWindNoise,
                value: _noiseCancellation,
                onChanged: _onNoiseChanged,
              ),
              SettingsSwitchTile(
                title: l10n.voiceNavigation,
                subtitle: l10n.voiceRouteInstructions,
                value: _voiceNavigation,
                onChanged: _onVoiceNavChanged,
              ),
            ],
          ),

          // BAĞLANTI — Bluetooth Cihazları satırı
          SettingsExpansionTile(
            icon: Icons.sensors_rounded,
            title: l10n.connectionSettings,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BluetoothDevicesPage(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bluetooth_rounded,
                        size: 20,
                        color: isDark
                            ? AppColors.darkPrimarySoftText
                            : AppColors.lightPrimarySoftText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.bluetoothDevices,
                          style: AppTextStyles.medium.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 19,
                        color: secondaryText.withValues(alpha: 0.55),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MusicModeOption extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _MusicModeOption({
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final idleBg = isDark
        ? AppColors.darkSurfaceContainer.withValues(alpha: 0.65)
        : const Color(0xFFF5F5F8);
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.05);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? softFill : idleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? softBorder : hairline,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: isSelected ? softText : secondaryText,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.medium.copyWith(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected ? softText : primaryText,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedOpacity(
              opacity: isSelected ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: Icon(
                Icons.check_rounded,
                size: 19,
                color: softText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
