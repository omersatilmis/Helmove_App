import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/services/callkit_incoming_service.dart';
import 'package:helmove/core/services/permissions_service.dart';
import 'package:helmove/core/utils/feed_fab_notifier.dart';
import 'package:helmove/core/utils/navigation_mode_notifier.dart';
import 'package:helmove/core/widgets/add_content_bottom_sheet.dart';
import 'package:helmove/core/widgets/quick_actions_bottom_sheet.dart';
import 'package:helmove/features/drawer/app_drawer.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_bloc.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_event.dart';
import 'package:helmove/l10n/app_localizations.dart';

final GlobalKey<ScaffoldState> mainScaffoldKey = GlobalKey<ScaffoldState>();

const double _kBarPadding = 4.0;
const double _kBarBorderWidth = 1.0;

double _barSlotHeight(double scale) => 50.0 * scale;

double _barBottomMargin(double viewBottom) => viewBottom > 0 ? viewBottom : 12.0;

/// Feed sayfasına ait FAB — dış Scaffold'da render edilir, böylece
/// yüzen alt barın üzerinde doğal olarak konumlanır.
class _HomeFeedFab extends StatelessWidget {
  final int currentBranchIndex;
  const _HomeFeedFab({required this.currentBranchIndex});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: feedFabVisibleNotifier,
      builder: (context, feedVisible, _) {
        final show = currentBranchIndex == 0 && feedVisible;
        return AnimatedSlide(
          offset: show ? Offset.zero : const Offset(0, 2.5),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOutCubic,
          child: AnimatedOpacity(
            opacity: show ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 220),
            child: GestureDetector(
              onTap: show ? () => AddContentBottomSheet.show(context) : null,
              child: Image.asset(
                'assets/icons/ic_add2.png',
                width: 54,
                height: 54,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Kabuğun alt menü barının kapladığı toplam yükseklik (hap bar + alt boşluk).
///
/// [BottomBarWrapper] `extendBody: true` kullandığı için sekme sayfalarının
/// gövdesi barın ARKASINA uzanır. Sayfanın altına sabitlenen öğeler (FAB,
/// buton, panel, harita toast'u) bu payı kendileri bırakmalı; yoksa barın
/// altında kalırlar. `viewPaddingOf` kullanıldığı için hem dış kabukta hem
/// alt sayfalarda aynı gerçek sistem alt boşluğunu döner.
double appBottomNavBarHeight(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
  final double scale = (size.width / 390).clamp(0.85, 1.2);
  return _barSlotHeight(scale) +
      (_kBarPadding * 2) +
      (_kBarBorderWidth * 2) +
      _barBottomMargin(viewBottom);
}

class BottomBarWrapper extends StatelessWidget {
  static bool _communicationPermissionsBootstrapped = false;

  final StatefulNavigationShell navigationShell;

  const BottomBarWrapper({super.key, required this.navigationShell});

  Future<void> _ensureCommunicationPermissions(BuildContext context) async {
    if (_communicationPermissionsBootstrapped) {
      return;
    }
    _communicationPermissionsBootstrapped = true;

    try {
      final l10n = AppLocalizations.of(context);
      if (l10n == null) {
        return;
      }
      final permissionsService = sl<PermissionsService>();
      final granted = await permissionsService.requestAllStartupPermissions();

      if (!context.mounted) {
        return;
      }

      if (!granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Expanded(child: Text(l10n.communicationPermissionsRequired)),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () =>
                      ScaffoldMessenger.of(context).hideCurrentSnackBar(),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: l10n.settings,
              textColor: Colors.white,
              onPressed: PermissionsService.openSettings,
            ),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      await sl<CallKitIncomingService>().requestPermissions();
    } catch (_) {
      // Best-effort.
    }
  }

  Future<void> _onDestinationSelected(
    BuildContext context,
    int uiIndex,
    int currentUiIndex,
  ) async {
    HapticFeedback.selectionClick();

    // Ortadaki '+' aksiyon butonu sekme değildir; balon buraya atlamaz.
    if (uiIndex == 2) {
      QuickActionsBottomSheet.show(context);
      return;
    }

    if (uiIndex == 4 && currentUiIndex != 4) {
      await ensureCommunicationRuntimeStarted();
      if (!context.mounted) {
        return;
      }

      await _ensureCommunicationPermissions(context);
      if (!context.mounted) {
        return;
      }

      final voiceSessionBloc = BlocProvider.of<VoiceSessionBloc>(context);
      final activeSessionId = voiceSessionBloc.state.session?.id;

      voiceSessionBloc.add(const GetMyVoiceSessionsEvent(immediate: true));

      if (activeSessionId != null && activeSessionId > 0) {
        voiceSessionBloc.add(
          GetVoiceSessionDetailsEvent(activeSessionId, immediate: true),
        );
      }
    }

    int shellIndex = uiIndex;
    if (uiIndex > 2) {
      shellIndex--;
    }

    // Homepage'e dönünce FAB'ı tekrar göster
    if (shellIndex == 0) {
      feedFabVisibleNotifier.value = true;
    }

    navigationShell.goBranch(
      shellIndex,
      initialLocation: shellIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const SizedBox.shrink();
    }

    // Shell indices: 0(Home), 1(Discover), 2(Map), 3(Communication)
    // UI indices:    0(Home), 1(Discover), 2(AddPost), 3(Map), 4(Communication)
    int currentUiIndex = navigationShell.currentIndex;
    if (currentUiIndex >= 2) {
      currentUiIndex++;
    }

    return ValueListenableBuilder<bool>(
      valueListenable: navigationModeNotifier,
      builder: (context, isNavigating, _) => Scaffold(
        key: mainScaffoldKey,
        resizeToAvoidBottomInset: false,
        extendBody: true,
        drawer: const AppDrawer(),
        body: navigationShell,
        // FAB yalnızca anasayfa branch'inde monte edilir. Diğer sekmelerde
        // görünmez FAB floating SnackBar hizasını bozuyordu.
        floatingActionButton: navigationShell.currentIndex == 0
            ? _HomeFeedFab(currentBranchIndex: navigationShell.currentIndex)
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: (isNavigating && navigationShell.currentIndex == 2)
            ? null
            : _GlassFloatingTabBar(
                currentUiIndex: currentUiIndex,
                isMapTab: navigationShell.currentIndex == 2,
                l10n: l10n,
                onSelect: (index) =>
                    _onDestinationSelected(context, index, currentUiIndex),
              ),
      ),
    );
  }
}

class _GlassTabItem {
  final int uiIndex;
  final String label;
  final String iconAsset;
  final String? selectedIconAsset;
  final bool isAction;

  const _GlassTabItem({
    required this.uiIndex,
    required this.label,
    required this.iconAsset,
    this.selectedIconAsset,
    this.isAction = false,
  });
}

class _GlassFloatingTabBar extends StatefulWidget {
  final int currentUiIndex;
  final bool isMapTab;
  final AppLocalizations l10n;
  final ValueChanged<int> onSelect;

  const _GlassFloatingTabBar({
    required this.currentUiIndex,
    required this.isMapTab,
    required this.l10n,
    required this.onSelect,
  });

  @override
  State<_GlassFloatingTabBar> createState() => _GlassFloatingTabBarState();
}

class _GlassFloatingTabBarState extends State<_GlassFloatingTabBar>
    with TickerProviderStateMixin {
  static const _slideSpring = SpringDescription(
    mass: 0.9,
    stiffness: 220,
    damping: 16,
  );
  static const _wobbleSpring = SpringDescription(
    mass: 0.65,
    stiffness: 260,
    damping: 11,
  );

  late final AnimationController _slideController;
  late final AnimationController _scaleXController;
  late final AnimationController _scaleYController;
  late final Listenable _pillAnimation;

  bool _hasInitialized = false;
  double _lastSlotWidth = 0;
  int _lastAnimatedUiIndex = -1;
  int _animToken = 0;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController.unbounded(vsync: this);
    _scaleXController = AnimationController.unbounded(vsync: this, value: 1.0);
    _scaleYController = AnimationController.unbounded(vsync: this, value: 1.0);
    _pillAnimation = Listenable.merge([
      _slideController,
      _scaleXController,
      _scaleYController,
    ]);
  }

  @override
  void dispose() {
    _slideController.dispose();
    _scaleXController.dispose();
    _scaleYController.dispose();
    super.dispose();
  }

  void _schedulePillLayoutSync(int uiIndex, double slotWidth) {
    if (slotWidth <= 0 || uiIndex == 2) {
      return;
    }

    if (_hasInitialized &&
        _lastAnimatedUiIndex == uiIndex &&
        (_lastSlotWidth - slotWidth).abs() <= 0.1) {
      return;
    }

    if (_syncScheduled) {
      return;
    }
    _syncScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) {
        return;
      }
      _syncPill(widget.currentUiIndex, slotWidth);
    });
  }

  void _syncPill(int targetUiIndex, double slotWidth) {
    if (slotWidth <= 0) {
      return;
    }

    // Savunma amaçlı: ortadaki '+' aksiyon butonuna balon asla oturmaz.
    if (targetUiIndex == 2) {
      return;
    }

    final targetX = targetUiIndex * slotWidth;

    if (!_hasInitialized) {
      _hasInitialized = true;
      _lastSlotWidth = slotWidth;
      _lastAnimatedUiIndex = targetUiIndex;
      _slideController.value = targetX;
      return;
    }

    if (targetUiIndex == _lastAnimatedUiIndex) {
      if ((_lastSlotWidth - slotWidth).abs() > 0.1) {
        _lastSlotWidth = slotWidth;
        _slideController.value = targetX;
      }
      return;
    }

    _lastSlotWidth = slotWidth;
    _lastAnimatedUiIndex = targetUiIndex;

    final token = ++_animToken;

    _slideController.animateWith(
      SpringSimulation(
        _slideSpring,
        _slideController.value,
        targetX,
        _slideController.velocity,
      ),
    );

    _playBalloonWobble(token);
  }

  Future<void> _playBalloonWobble(int token) async {
    // 1. Kayarken yatayda uzama (su balonu esnemesi)
    await Future.wait([
      _scaleXController.animateTo(
        1.12,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOut,
      ),
      _scaleYController.animateTo(
        0.90,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOut,
      ),
    ]);
    if (!mounted || token != _animToken) {
      return;
    }

    // 2. Varışta/duvara çarpmada ezilme (squish)
    await Future.wait([
      _scaleXController.animateTo(
        0.91,
        duration: const Duration(milliseconds: 105),
        curve: Curves.easeInOut,
      ),
      _scaleYController.animateTo(
        1.09,
        duration: const Duration(milliseconds: 105),
        curve: Curves.easeInOut,
      ),
    ]);
    if (!mounted || token != _animToken) {
      return;
    }

    // 3. Yaylanarak 1:1 ölçeğe oturma (liquid wobble)
    _scaleXController.animateWith(
      SpringSimulation(
        _wobbleSpring,
        _scaleXController.value,
        1.0,
        _scaleXController.velocity,
      ),
    );
    _scaleYController.animateWith(
      SpringSimulation(
        _wobbleSpring,
        _scaleYController.value,
        1.0,
        _scaleYController.velocity,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _GlassFloatingTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUiIndex != widget.currentUiIndex &&
        _lastSlotWidth > 0) {
      _syncPill(widget.currentUiIndex, _lastSlotWidth);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;

    final double scale = (size.width / 390).clamp(0.85, 1.2);
    final double slotHeight = _barSlotHeight(scale);
    final double bottomMargin = _barBottomMargin(viewBottom);
    final double barWidth = math.min(size.width * 0.88, 376.0);
    final double iconSizeUnselected = 26.0 * scale;
    final double iconSizeSelected = 29.0 * scale;
    final double addIconSize = 44.0 * scale;

    final items = <_GlassTabItem>[
      _GlassTabItem(
        uiIndex: 0,
        label: widget.l10n.home,
        iconAsset: 'assets/icons/ic_home1.png',
        selectedIconAsset: 'assets/icons/ic_home2.png',
      ),
      _GlassTabItem(
        uiIndex: 1,
        label: widget.l10n.bottomNavRoutes,
        iconAsset: 'assets/icons/ic_discover1.png',
        selectedIconAsset: 'assets/icons/ic_discover2.png',
      ),
      _GlassTabItem(
        uiIndex: 2,
        label: widget.l10n.add,
        iconAsset: 'assets/icons/ic_community.png',
        isAction: true,
      ),
      _GlassTabItem(
        uiIndex: 3,
        label: widget.l10n.map,
        iconAsset: 'assets/icons/ic_map1.png',
        selectedIconAsset: 'assets/icons/ic_map2.png',
      ),
      _GlassTabItem(
        uiIndex: 4,
        label: widget.l10n.bottomNavCommunication,
        iconAsset: 'assets/icons/ic_comm1.png',
        selectedIconAsset: 'assets/icons/ic_comm2.png',
      ),
    ];

    final double innerWidth =
        barWidth - (_kBarPadding * 2) - (_kBarBorderWidth * 2);
    final double slotWidth = innerWidth / items.length;
    if (!_hasInitialized || (_lastSlotWidth - slotWidth).abs() > 0.1) {
      _schedulePillLayoutSync(widget.currentUiIndex, slotWidth);
    }

    final double barHeight =
        slotHeight + (_kBarPadding * 2) + (_kBarBorderWidth * 2);
    final double totalHeight = barHeight + bottomMargin;

    final surface = theme.colorScheme.surface;
    final scrimColors = isDark
        ? const [
            Color.fromRGBO(9, 9, 11, 0.0),
            Color.fromRGBO(9, 9, 11, 0.35),
            Color.fromRGBO(9, 9, 11, 0.80),
          ]
        : [
            surface.withValues(alpha: 0.0),
            surface.withValues(alpha: 0.35),
            surface.withValues(alpha: 0.78),
          ];

    final glassColors = isDark
        ? (widget.isMapTab
              ? [
                  Colors.white.withValues(alpha: 0.11),
                  const Color.fromRGBO(20, 20, 24, 0.62),
                  const Color.fromRGBO(12, 12, 16, 0.74),
                ]
              : [
                  Colors.white.withValues(alpha: 0.08),
                  const Color.fromRGBO(20, 20, 24, 0.44),
                  const Color.fromRGBO(12, 12, 16, 0.56),
                ])
        : (widget.isMapTab
              ? [
                  Colors.white.withValues(alpha: 0.80),
                  surface.withValues(alpha: 0.66),
                  surface.withValues(alpha: 0.76),
                ]
              : [
                  Colors.white.withValues(alpha: 0.66),
                  surface.withValues(alpha: 0.48),
                  surface.withValues(alpha: 0.60),
                ]);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.26)
        : Colors.black.withValues(alpha: 0.10);

    final pillBorderColor = isDark
        ? Colors.white.withValues(alpha: 0.52)
        : Colors.white.withValues(alpha: 0.86);

    final pillColors = isDark
        ? [
            Colors.white.withValues(alpha: 0.18),
            Colors.white.withValues(alpha: 0.03),
            Colors.white.withValues(alpha: 0.09),
          ]
        : [
            Colors.white.withValues(alpha: 0.74),
            theme.colorScheme.primary.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.38),
          ];

    final pillBgColor = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : theme.colorScheme.primary.withValues(alpha: 0.08);

    final pillGlowColor = isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.black.withValues(alpha: 0.08);

    return SizedBox(
      height: totalHeight,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Sistem navigasyon barının yalnızca alt yarısını kaplayan gradyan scrim
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: (bottomMargin * 0.5).roundToDouble(),
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.55, 1.0],
                    colors: scrimColors,
                  ),
                ),
              ),
            ),
          ),

          // Yüzen buzlu cam hap bar
          Padding(
            padding: EdgeInsets.only(bottom: bottomMargin),
            child: Container(
              width: barWidth,
              height: barHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.52 : 0.14),
                    offset: Offset(0, isDark ? 12 : 10),
                    blurRadius: isDark ? 22 : 20,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: glassColors,
                      ),
                      border: Border.all(
                        color: borderColor,
                        width: _kBarBorderWidth,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(_kBarPadding),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Seken su balonu aktif sekme kapsülü
                          if (slotWidth > 0)
                            Positioned(
                              left: 0,
                              top: 0,
                              width: slotWidth,
                              height: slotHeight,
                              child: IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: _pillAnimation,
                                  builder: (context, child) {
                                    final double dx = _hasInitialized
                                        ? _slideController.value
                                        : widget.currentUiIndex * slotWidth;
                                    return Transform.translate(
                                      offset: Offset(dx, 0),
                                      child: Transform(
                                        alignment: Alignment.center,
                                        transform: Matrix4.diagonal3Values(
                                          _scaleXController.value,
                                          _scaleYController.value,
                                          1.0,
                                        ),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: pillBgColor,
                                      borderRadius: BorderRadius.circular(999),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        stops: const [0.0, 0.5, 1.0],
                                        colors: pillColors,
                                      ),
                                      border: Border.all(
                                        color: pillBorderColor,
                                        width: 1.0,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: pillGlowColor,
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // 5 ikon yuvası (0,1,3,4 sekme — 2 ortadaki '+' aksiyonu)
                          Row(
                            children: items.map((item) {
                              final isSelected =
                                  !item.isAction &&
                                  widget.currentUiIndex == item.uiIndex;
                              final iconSize = item.isAction
                                  ? addIconSize
                                  : (isSelected
                                        ? iconSizeSelected
                                        : iconSizeUnselected);
                              final asset =
                                  isSelected && item.selectedIconAsset != null
                                  ? item.selectedIconAsset!
                                  : item.iconAsset;

                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: isSelected,
                                  label: item.label,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => widget.onSelect(item.uiIndex),
                                    child: SizedBox(
                                      height: slotHeight,
                                      child: Center(
                                        child: Image.asset(
                                          asset,
                                          width: iconSize,
                                          height: iconSize,
                                          color: item.isAction
                                              ? theme.colorScheme.primary
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
