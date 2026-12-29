import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../providers/map_bloc.dart';
import '../providers/map_event.dart';
import '../../../voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../../voice_session/presentation/bloc/voice_session_state.dart';
import '../../../voice_session/domain/entities/voice_session_participant_entity.dart';

class NavigationTopHud extends StatelessWidget {
  const NavigationTopHud({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MapBloc, MapState>(
      buildWhen: (p, c) =>
          p.isNavigating != c.isNavigating ||
          p.selectedStepIndex != c.selectedStepIndex ||
          p.routeOptions != c.routeOptions,
      builder: (context, state) {
        if (!state.isNavigating || state.routeOptions.isEmpty) {
          return const SizedBox.shrink();
        }

        final route = state.routeOptions[state.selectedRouteIndex];
        final steps = route.steps;
        final idx = state.selectedStepIndex ?? 0;
        final step = idx < steps.length ? steps[idx] : null;
        final nextStep = (idx + 1) < steps.length ? steps[idx + 1] : null;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E).withValues(alpha: 0.93),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      _ManeuverIcon(
                        type: step?.maneuverType,
                        modifier: step?.maneuverModifier,
                        size: 44,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              step?.instruction ??
                                  AppLocalizations.of(context)!.continueOnRoute,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (step?.name != null &&
                                step!.name!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                step.name!,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (step != null) ...[
                        const SizedBox(width: 12),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatDist(step.distanceMeters),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                height: 1.0,
                              ),
                            ),
                            if (nextStep != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ManeuverIcon(
                                    type: nextStep.maneuverType,
                                    modifier: nextStep.maneuverModifier,
                                    size: 16,
                                    color: Colors.white54,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _formatDist(nextStep.distanceMeters),
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
          ),
        );
      },
    );
  }

  static String _formatDist(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.toInt()} m';
  }
}

/// Navigasyon sırasında o an konuşan kişi(leri) gösterir (Discord tarzı).
/// Kaynak: VoiceSessionBloc.activeSpeakers (LiveKit ses seviyesi) — backend
/// değişikliği gerekmez.
class NavigationSpeakingIndicator extends StatelessWidget {
  const NavigationSpeakingIndicator({super.key});

  static const Color _speakGreen = Color(0xFF3BA55D);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceSessionBloc, VoiceSessionState>(
      buildWhen: (p, c) =>
          p.activeSpeakers != c.activeSpeakers ||
          p.session != c.session ||
          p.currentUserId != c.currentUserId,
      builder: (context, state) {
        final session = state.session;
        if (session == null || state.activeSpeakers.isEmpty) {
          return const SizedBox.shrink();
        }
        final speakingIds = state.activeSpeakers.toSet();
        final speakers = session.participants
            .where((p) => speakingIds.contains(p.userId.toString()))
            .toList();
        if (speakers.isEmpty) return const SizedBox.shrink();

        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E).withValues(alpha: 0.93),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _speakGreen.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _PulsingDot(color: _speakGreen),
                const SizedBox(width: 8),
                _AvatarStack(
                  speakers: speakers.take(3).toList(),
                  ringColor: _speakGreen,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    _label(
                      speakers,
                      state.currentUserId,
                      AppLocalizations.of(context)!,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _displayName(
    VoiceSessionParticipantEntity p,
    int? me,
    AppLocalizations l10n,
  ) {
    if (me != null && p.userId == me) return l10n.you;
    final full = [p.firstName, p.lastName]
        .where((s) => s != null && s.trim().isNotEmpty)
        .map((s) => s!.trim())
        .join(' ');
    if (full.isNotEmpty) return full;
    if (p.username != null && p.username!.trim().isNotEmpty) {
      return p.username!.trim();
    }
    return l10n.riderLabel;
  }

  static String _label(
    List<VoiceSessionParticipantEntity> speakers,
    int? me,
    AppLocalizations l10n,
  ) {
    if (speakers.length == 1) {
      final speaker = speakers.first;
      // Kimlik üzerinden karşılaştırılır — çevrilmiş ada bakmak dil
      // değiştiğinde sessizce yanlış dalı seçerdi.
      if (me != null && speaker.userId == me) return l10n.youAreSpeaking;
      return l10n.someoneSpeaking(_displayName(speaker, me, l10n));
    }
    return l10n.multipleSpeaking(
      _displayName(speakers.first, me, l10n),
      speakers.length - 1,
    );
  }
}

class _AvatarStack extends StatelessWidget {
  final List<VoiceSessionParticipantEntity> speakers;
  final Color ringColor;
  const _AvatarStack({required this.speakers, required this.ringColor});

  @override
  Widget build(BuildContext context) {
    const double size = 26;
    const double overlap = 16;
    final width = size + (speakers.length - 1) * overlap;
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          for (int i = 0; i < speakers.length; i++)
            Positioned(left: i * overlap, child: _avatar(speakers[i], size)),
        ],
      ),
    );
  }

  Widget _avatar(VoiceSessionParticipantEntity p, double size) {
    final hasImg = p.profileImage != null && p.profileImage!.trim().isNotEmpty;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF2A2A40),
        border: Border.all(color: ringColor, width: 2),
      ),
      child: ClipOval(
        child: hasImg
            ? Image.network(
                p.profileImage!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initials(p),
              )
            : _initials(p),
      ),
    );
  }

  Widget _initials(VoiceSessionParticipantEntity p) {
    final source = (p.firstName?.trim().isNotEmpty ?? false)
        ? p.firstName!.trim()
        : (p.username?.trim().isNotEmpty ?? false)
        ? p.username!.trim()
        : '?';
    return Center(
      child: Text(
        source.substring(0, 1).toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return SizedBox(
          width: 16,
          height: 16,
          child: Center(
            child: Container(
              width: 9 + t * 3,
              height: 9 + t * 3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.5 * (1 - t)),
                    blurRadius: 6 + t * 6,
                    spreadRadius: t * 2,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class NavigationBottomHud extends StatelessWidget {
  final double? currentSpeedKmh;
  final ValueListenable<double?>? speedListenable;

  const NavigationBottomHud({
    super.key,
    this.currentSpeedKmh,
    this.speedListenable,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MapBloc, MapState>(
      buildWhen: (p, c) =>
          p.isNavigating != c.isNavigating ||
          p.routeOptions != c.routeOptions ||
          p.selectedRouteIndex != c.selectedRouteIndex ||
          p.selectedStepIndex != c.selectedStepIndex,
      builder: (context, state) {
        if (!state.isNavigating) return const SizedBox.shrink();

        final l10n = AppLocalizations.of(context)!;
        double remainingKm = 0;
        int remainingSec = 0;

        if (state.routeOptions.isNotEmpty) {
          final route = state.routeOptions[state.selectedRouteIndex];
          final passedSteps = state.selectedStepIndex ?? 0;
          remainingKm = route.distanceMeters / 1000;
          remainingSec = route.durationSeconds.toInt();
          // Subtract passed steps
          for (int i = 0; i < passedSteps && i < route.steps.length; i++) {
            remainingKm -= route.steps[i].distanceMeters / 1000;
            remainingSec -= route.steps[i].durationSeconds.toInt();
          }
          if (remainingKm < 0) remainingKm = 0;
          if (remainingSec < 0) remainingSec = 0;
        }

        final eta = DateTime.now().add(Duration(seconds: remainingSec));
        final etaStr =
            '${eta.hour.toString().padLeft(2, '0')}:${eta.minute.toString().padLeft(2, '0')}';

        final speedStr = currentSpeedKmh != null
            ? currentSpeedKmh!.toStringAsFixed(0)
            : '—';
        // Bottom bar navigasyonda gizli — HUD ekranın en altına yapışsın,
        // sadece home indicator (safe area) kadar iç boşluk bırak.
        final bottomSafe = MediaQuery.paddingOf(context).bottom;

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E).withValues(alpha: 0.94),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
            ),
          ),
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + bottomSafe),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Üst satır: bilgi pilleri tam genişlikte eşit dağılım
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  speedListenable != null
                      ? ValueListenableBuilder<double?>(
                          valueListenable: speedListenable!,
                          builder: (context, speed, _) => _InfoPill(
                            top: speed != null
                                ? speed.toStringAsFixed(0)
                                : '—',
                            bottom: l10n.speedUnitKmh,
                            icon: Icons.speed,
                          ),
                        )
                      : _InfoPill(
                          top: speedStr,
                          bottom: l10n.speedUnitKmh,
                          icon: Icons.speed,
                        ),
                      _InfoPill(
                        top: remainingKm >= 1
                            ? remainingKm.toStringAsFixed(1)
                            : (remainingKm * 1000).toInt().toString(),
                        bottom: remainingKm >= 1 ? 'km' : 'm',
                        icon: Icons.route,
                      ),
                      _InfoPill(
                        top: etaStr,
                        bottom: 'tahmini',
                        icon: Icons.schedule,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Alt satır: butonlar sağa yaslanmış
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _MenuButton(),
                      const SizedBox(width: 10),
                      Builder(
                        builder: (context) {
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          return SizedBox(
                            height: 44,
                            child: TextButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                context.read<MapBloc>().add(
                                  MapStopNavigationPressed(),
                                );
                              },
                              icon: const Icon(
                                Icons.stop_circle_rounded,
                                size: 19,
                              ),
                              label: Text(
                                l10n.map_stop_navigation,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                backgroundColor: isDark
                                    ? AppColors.darkDangerSoftFill
                                    : AppColors.lightDangerSoftFill,
                                foregroundColor: isDark
                                    ? AppColors.darkDangerSoftText
                                    : AppColors.lightDangerSoftText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: isDark
                                        ? AppColors.darkDangerSoftBorder
                                        : AppColors.lightDangerSoftBorder,
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
        );
      },
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String top;
  final String bottom;
  final IconData icon;

  const _InfoPill({
    required this.top,
    required this.bottom,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.white54),
        const SizedBox(width: 4),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              top,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                height: 1.0,
              ),
            ),
            Text(
              bottom,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Menü butonu ────────────────────────────────────────────────────────────
class _MenuButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showNavMenu(context),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: const Icon(
          Icons.grid_view_rounded,
          color: Colors.white,
          size: 20,
        ),
      ),
    );
  }

  void _showNavMenu(BuildContext context) {
    final router = GoRouter.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _NavMenuSheet(router: router),
    );
  }
}

class _NavMenuSheet extends StatelessWidget {
  final GoRouter router;
  const _NavMenuSheet({required this.router});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 20),
              _NavTile(
                icon: Icons.home_outlined,
                label: l10n.home,
                onTap: () {
                  Navigator.of(context).pop();
                  router.go('/homepage');
                },
              ),
              const SizedBox(height: 8),
              _NavTile(
                icon: Icons.route_outlined,
                label: l10n.bottomNavRoutes,
                onTap: () {
                  Navigator.of(context).pop();
                  router.go('/routes');
                },
              ),
              const SizedBox(height: 8),
              _NavTile(
                icon: Icons.headset_mic_outlined,
                label: l10n.bottomNavCommunication,
                onTap: () {
                  Navigator.of(context).pop();
                  router.go('/communication');
                },
              ),
            ],
          ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: theme.colorScheme.primary),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Manevra ikonu ──────────────────────────────────────────────────────────
class _ManeuverIcon extends StatelessWidget {
  final String? type;
  final String? modifier;
  final double size;
  final Color? color;

  const _ManeuverIcon({this.type, this.modifier, this.size = 40, this.color});

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? Colors.white;
    final data = _iconFor(type, modifier);
    return Transform(
      alignment: Alignment.center,
      transform: _rotationFor(type, modifier),
      child: Icon(data, color: iconColor, size: size),
    );
  }

  static IconData _iconFor(String? type, String? modifier) {
    final t = type?.toLowerCase() ?? '';
    final m = modifier?.toLowerCase() ?? '';

    if (t == 'arrive') return Icons.location_on;
    if (t == 'depart') return Icons.navigation;
    if (t == 'roundabout' || t == 'rotary') {
      return m.contains('left')
          ? Icons.roundabout_left
          : Icons.roundabout_right;
    }
    if (t == 'turn' || t == 'on ramp' || t == 'off ramp' || t == 'fork') {
      if (m.contains('uturn')) {
        return m.contains('left') ? Icons.u_turn_left : Icons.u_turn_right;
      }
      if (m.contains('sharp left') || m.contains('left')) {
        return Icons.turn_left;
      }
      if (m.contains('sharp right') || m.contains('right')) {
        return Icons.turn_right;
      }
      return Icons.straight;
    }
    if (t == 'continue' || t == 'new name' || t == 'merge') {
      if (m.contains('left')) return Icons.turn_slight_left;
      if (m.contains('right')) return Icons.turn_slight_right;
    }
    return Icons.straight;
  }

  static Matrix4 _rotationFor(String? type, String? modifier) {
    final t = type?.toLowerCase() ?? '';
    if (t == 'depart') {
      return Matrix4.rotationZ(0);
    }
    return Matrix4.identity();
  }
}
