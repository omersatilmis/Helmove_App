import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/services/callkit_incoming_service.dart';
import 'package:helmove/core/services/permissions_service.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/navigation_mode_notifier.dart';
import 'package:helmove/core/utils/feed_fab_notifier.dart';
import 'package:helmove/core/widgets/add_content_bottom_sheet.dart';
import 'package:helmove/core/widgets/quick_actions_bottom_sheet.dart';
import 'package:helmove/features/drawer/app_drawer.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_bloc.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_event.dart';
import 'package:helmove/l10n/app_localizations.dart';

final GlobalKey<ScaffoldState> mainScaffoldKey = GlobalKey<ScaffoldState>();

/// Feed sayfasına ait FAB — dış Scaffold'da render edilir, böylece
/// NavigationBar'ın üzerinde doğal olarak konumlanır.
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

/// Kabuğun alt menü barının kapladığı yükseklik.
///
/// [BottomBarWrapper] `extendBody: true` kullandığı için sekme sayfalarının
/// gövdesi barın ARKASINA uzanır. Sayfanın altına sabitlenen öğeler (FAB,
/// buton, panel) bu payı kendileri bırakmalı; yoksa barın altında kalırlar.
/// Formül barın kendi hesabıyla aynı kalsın diye tek yerde tutulur.
double appBottomNavBarHeight(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final bottomPadding = MediaQuery.paddingOf(context).bottom;
  final double scale = (size.width / 390).clamp(0.85, 1.2);
  return (50.0 * scale) + (bottomPadding > 0 ? bottomPadding : 14.0);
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
                  Expanded(
                    child: Text(l10n.communicationPermissionsRequired),
                  ),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const SizedBox.shrink();
    }

    // RESPONSIVE ÖLÇEKLEME: Ekran genişliğine göre 0.85 ile 1.2 arasında bir çarpan üretir.
    // Standart 390px genişliği (iPhone 12/13 vs) baz alınmıştır.
    final double scale = (size.width / 390).clamp(0.85, 1.2);

    // Responsive değişkenler (Sadece scale ile çarpıyoruz)
    final double iconSizeUnselected = 30.0 * scale;
    final double iconSizeSelected = 33.0 * scale;
    final double addIconSize = 54.0 * scale;
    final double fontSize = 11.0 * scale;

    // Barın yüksekliği: ikon alanı (yukarı doğru ferah) + cihazın alt boşluğu
    // (Home çizgisi). Eskiden içerik 20*scale idi → alt boşluğu olmayan
    // telefonlarda bar çok sıkışık/kötü görünüyordu. İçerik belirgin artırıldı
    // ve alt boşluk yokken tabana rahat bir minimum bırakıldı.
    final double navBarHeight = appBottomNavBarHeight(context);

    // Shell indices: 0(Home), 1(Discover), 2(Map), 3(Communication)
    // UI indices:    0(Home), 1(Discover), 2(AddPost), 3(Map), 4(Communication)
    int currentIndex = navigationShell.currentIndex;
    if (currentIndex >= 2) {
      currentIndex++;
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
      // _HomeFeedFab görünmez (AnimatedSlide/Opacity) ama LAYOUT'ta yer
      // kaplamaya devam ediyordu; Flutter floating SnackBar'ı FAB varsa onun
      // üst kenarına hizaladığından uyarılar alt bara değil, görünmeyen FAB'ın
      // üstüne — yani ekranın ortalarına — çıkıyordu.
      floatingActionButton: navigationShell.currentIndex == 0
          ? _HomeFeedFab(currentBranchIndex: navigationShell.currentIndex)
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: (isNavigating && navigationShell.currentIndex == 2) ? null : NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: Colors.transparent,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppTextStyles.bold.copyWith(
                fontSize: fontSize, // Responsive font
                fontStyle: FontStyle.normal,
                color: theme.colorScheme.primary,
              );
            }
            return AppTextStyles.medium.copyWith(
              fontSize: fontSize, // Responsive font
              fontStyle: FontStyle.normal,
              color: const Color.fromARGB(255, 128, 117, 104),
            );
          }),
        ),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: NavigationBar(
              height: navBarHeight, // Responsive yükseklik
              elevation: 0,
              backgroundColor: theme.colorScheme.surface.withAlpha(180),
              selectedIndex: currentIndex,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
              onDestinationSelected: (index) async {
                if (index == 2) {
                  QuickActionsBottomSheet.show(context);
                  return;
                }

                if (index == 4 && currentIndex != 4) {
                  await ensureCommunicationRuntimeStarted();
                  if (!context.mounted) {
                    return;
                  }

                  await _ensureCommunicationPermissions(context);
                  if (!context.mounted) {
                    return;
                  }

                  final voiceSessionBloc = BlocProvider.of<VoiceSessionBloc>(
                    context,
                  );
                  final activeSessionId = voiceSessionBloc.state.session?.id;

                  voiceSessionBloc.add(
                    const GetMyVoiceSessionsEvent(immediate: true),
                  );

                  if (activeSessionId != null && activeSessionId > 0) {
                    voiceSessionBloc.add(
                      GetVoiceSessionDetailsEvent(
                        activeSessionId,
                        immediate: true,
                      ),
                    );
                  }
                }

                int shellIndex = index;
                if (index > 2) {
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
              },
              destinations: [
                NavigationDestination(
                  icon: Image.asset(
                    'assets/icons/ic_home1.png',
                    width: iconSizeUnselected,
                    height: iconSizeUnselected,
                  ),
                  selectedIcon: Image.asset(
                    'assets/icons/ic_home2.png',
                    width: iconSizeSelected,
                    height: iconSizeSelected,
                  ),
                  label: l10n.home,
                ),
                NavigationDestination(
                  icon: Image.asset(
                    'assets/icons/ic_discover1.png',
                    width: iconSizeUnselected,
                    height: iconSizeUnselected,
                  ),
                  selectedIcon: Image.asset(
                    'assets/icons/ic_discover2.png',
                    width: iconSizeSelected,
                    height: iconSizeSelected,
                  ),
                  label: l10n.bottomNavRoutes,
                ),
                NavigationDestination(
                  icon: Image.asset(
                    'assets/icons/ic_community.png',
                    width: addIconSize,
                    height: addIconSize,
                    color: theme.colorScheme.primary,
                  ),
                  label: l10n.add,
                ),
                NavigationDestination(
                  icon: Image.asset(
                    'assets/icons/ic_map1.png',
                    width: iconSizeUnselected,
                    height: iconSizeUnselected,
                  ),
                  selectedIcon: Image.asset(
                    'assets/icons/ic_map2.png',
                    width: iconSizeSelected,
                    height: iconSizeSelected,
                  ),
                  label: l10n.map,
                ),
                NavigationDestination(
                  icon: Image.asset(
                    'assets/icons/ic_comm1.png',
                    width: iconSizeUnselected,
                    height: iconSizeUnselected,
                  ),
                  selectedIcon: Image.asset(
                    'assets/icons/ic_comm2.png',
                    width: iconSizeSelected,
                    height: iconSizeSelected,
                  ),
                  label: l10n.bottomNavCommunication,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
