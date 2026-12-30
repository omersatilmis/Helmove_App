import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/app/bottom_bar.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/navigation/navigator_keys.dart';
import 'package:helmove/features/auth/presentation/pages/login_page.dart';
import 'package:helmove/features/auth/presentation/pages/register_page.dart';
import 'package:helmove/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:helmove/features/auth/presentation/pages/forgot_password_confirm_page.dart';
import 'package:helmove/features/auth/presentation/pages/register_confirm_page.dart';
import 'package:helmove/features/auth/presentation/pages/pre_auth_page.dart';
import 'package:helmove/features/auth/presentation/pages/complete_profile_page.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/features/communication/presentation/models/invite_args.dart';
import '../../features/communication/presentation/pages/invite_page.dart';
import 'package:helmove/core/widgets/app_bloc_listener.dart';
import 'package:helmove/features/onboarding/presentation/pages/onboarding_page.dart';

// 🔥 YENİ SAYFALARIN IMPORTLARI
import 'package:helmove/features/homepage/presentation/pages/home_page.dart';
import 'package:helmove/features/voice_session/presentation/bloc/voice_session_bloc.dart';
import 'package:helmove/features/discover/presentation/bloc/discover_bloc.dart';
import 'package:helmove/features/discover/presentation/pages/discover_search_page.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/presentation/bloc/route_detail/route_detail_bloc.dart';
import 'package:helmove/features/routes/presentation/bloc/routes_feed/routes_feed_bloc.dart';
import 'package:helmove/features/gpx/domain/entities/gpx_document.dart';
import 'package:helmove/features/gpx/presentation/pages/gpx_preview_page.dart';
import 'package:helmove/features/routes/presentation/pages/route_detail_page.dart';
import 'package:helmove/features/routes/presentation/pages/routes_page.dart';
import 'package:helmove/features/addpost/presentation/pages/add_post_page.dart';
import 'package:helmove/features/map/presentation/pages/map_page.dart';
import 'package:helmove/features/map/presentation/providers/map_bloc.dart';
import 'package:helmove/features/map/presentation/models/route_planner_args.dart';
import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/features/group_ride/presentation/pages/ride_route_preview_page.dart';
import 'package:helmove/core/utils/map_route_preload_notifier.dart';
import 'package:helmove/core/utils/route_geometry.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point, Position;
import 'package:helmove/features/communication/presentation/pages/communication_page.dart';
import 'package:helmove/features/communication/presentation/pages/create_group_ride.dart';
import 'package:helmove/features/communication/presentation/pages/discover_rides_page.dart';
import 'package:helmove/features/communication/presentation/pages/ride_detail_page.dart';
import 'package:helmove/features/group_ride/domain/entities/group_ride_summary.dart';
import 'package:helmove/features/group_ride/presentation/bloc/discover_rides/discover_rides_bloc.dart';
import 'package:helmove/features/group_ride/presentation/bloc/ride_detail/ride_detail_bloc.dart';
import 'package:helmove/features/group_ride/presentation/bloc/ride_detail/ride_detail_event.dart';
import 'package:helmove/features/communication/presentation/pages/group_page.dart';
import 'package:helmove/features/communication/presentation/pages/group_settings.dart';
import 'package:helmove/features/group_ride/presentation/chat/group_ride_chat_page.dart';
import 'package:helmove/features/media/presentation/pages/prepare_media_page.dart';
import 'package:helmove/features/group_ride/presentation/models/group_ride_args.dart';
import 'package:helmove/features/group_ride/presentation/bloc/group_ride_bloc.dart';

// Drawer Sayfalarının Importları
import 'package:helmove/features/profile/presentation/pages/profile_page.dart';
import 'package:helmove/features/profile/presentation/pages/edit_profile.dart';
import 'package:helmove/features/plan/presentation/pages/plan_page.dart';
import 'package:helmove/features/communities/presentation/pages/communities_page.dart';
import 'package:helmove/features/settings/presentation/pages/settings_page.dart';
import 'package:helmove/features/help/presentation/pages/help_page.dart';
import 'package:helmove/features/settings/presentation/pages/my_garage_page.dart';
import 'package:helmove/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:helmove/features/ride_history/presentation/pages/ride_detail_page.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/my_routes/presentation/pages/my_routes_page.dart';
import 'package:helmove/features/live_share/presentation/pages/live_track_page.dart';
import 'package:helmove/features/settings/presentation/pages/support/feedback_page.dart';
import 'package:helmove/core/presentation/pages/web_view_page.dart';
import 'package:helmove/features/settings/presentation/pages/blocked_users_page.dart';
import 'package:helmove/features/settings/presentation/pages/security_page.dart';
import 'package:helmove/features/settings/presentation/pages/change_password_page.dart';
import 'package:helmove/features/account/presentation/pages/delete_account_page.dart';
import 'package:helmove/features/account/presentation/pages/account_restore_page.dart';

// Homepage den girilen sayfaların Importları
import 'package:helmove/features/messages/presentation/pages/messages_page.dart';
import 'package:helmove/features/messages/presentation/pages/chat_page.dart';
import 'package:helmove/features/notification/presentation/pages/notification_page.dart';

// Profile Jots Tabından açılan sayfa
import 'package:helmove/features/content/jots/presentation/pages/create_jot_page.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_bloc.dart';
import 'package:helmove/features/content/posts/presentation/pages/user_posts_feed_page.dart';
import 'package:helmove/features/content/posts/presentation/bloc/posts_bloc.dart';

// Arkadaşlık sayfası
import 'package:helmove/features/friendship/presentation/pages/friends_page.dart';
import 'package:helmove/l10n/app_localizations.dart';

// --- Placeholder (Hala yapmadığımız yan sayfalar için kalsın) ---
class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Text(title)),
  );
}
// -------------------------------------

// --- REFACTOR: Router'ı bir fonksiyon haline getirdik ---
// Böylece AuthProvider'ı dinleyip yönlendirme yapabiliriz.

GoRouter createRouter(AuthProvider authProvider, bool hasShownOnboarding) {
  int? parseRouteInt(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return int.tryParse(raw);
  }

  GroupRideArgs? resolveGroupRideArgs(GoRouterState state) {
    final extraArgs = GroupRideArgs.fromExtra(state.extra);
    if (extraArgs != null) {
      final hasAnyValidId =
          extraArgs.rideId > 0 || ((extraArgs.sessionId ?? 0) > 0);
      if (hasAnyValidId) {
        return extraArgs;
      }
    }

    final rideId =
        parseRouteInt(state.pathParameters['rideId']) ??
        parseRouteInt(state.uri.queryParameters['rideId']);
    final sessionId =
        parseRouteInt(state.pathParameters['sessionId']) ??
        parseRouteInt(state.uri.queryParameters['sessionId']);

    if ((rideId ?? 0) <= 0 && (sessionId ?? 0) <= 0) {
      return null;
    }

    final effectiveRideId = (rideId != null && rideId > 0)
        ? rideId
        : (sessionId ?? 0);
    final nameCandidate = state.uri.queryParameters['groupName']?.trim();

    return GroupRideArgs(
      rideId: effectiveRideId,
      sessionId: sessionId,
      // Saf fonksiyon — context yok. Ad boşsa sayfa başlığı bu yedeğe düşer;
      // ekranda gösterilmeden önce çevrilmesi gerekiyorsa GroupPage'de
      // l10n.groupRide ile değiştirilmeli.
      groupName: (nameCandidate == null || nameCandidate.isEmpty)
          ? 'Grup Sürüşü'
          : nameCandidate,
    );
  }

  /// Grup sürüşü sayfalarını kendi bloc'larıyla sarar. Bu sayfalar root
  /// navigator'da açıldığından (bkz. parentNavigatorKey: rootNavigatorKey)
  /// StatefulShellRoute'un bottom-bar seviyesindeki MultiBlocProvider'ı artık
  /// ata değil; blocları route seviyesinde sağlayıp sayfayı her navigator'da
  /// self-contained yaparız.
  /// GroupRideBloc factory → create ile sahiplen/dispose; VoiceSessionBloc
  /// singleton → .value (sayfa kapanınca dispose edilmemeli, başka yerler kullanır).
  Widget withGroupBlocs(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<GroupRideBloc>()),
        BlocProvider.value(value: sl<VoiceSessionBloc>()),
      ],
      child: child,
    );
  }

  Widget groupPageWithBlocs(GroupRideArgs args) =>
      withGroupBlocs(GroupPage(data: args));

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    refreshListenable: authProvider,
    initialLocation: hasShownOnboarding ? '/pre-auth' : '/onboarding',

    // Unified Redirect Guard (Auth)
    redirect: (context, state) async {
      // Auth Logic
      // Kullanıcı giriş yapmış mı?
      bool isLoggedIn = authProvider.isAuthenticated;

      // Eğer senkron kontrolde giriş yoksa, asenkron (local token) kontrol et
      if (!isLoggedIn) {
        isLoggedIn = await authProvider.checkAuthStatus();
      }

      final path = state.uri.path;
      final isPreAuth = path == '/pre-auth';
      final isLoggingIn = path == '/login';
      final isRegistering = path == '/register';
      final isForgotPassword = path == '/forgot-password';
      final isForgotPasswordConfirm = path == '/forgot-password/confirm';
      final isOnboarding = path == '/onboarding';
      final isRegisterConfirm = path == '/register/confirm';
      final isCompleteProfile = path == '/complete-profile';
      final isPublicAuthRoute =
          isPreAuth ||
          isLoggingIn ||
          isRegistering ||
          isForgotPassword ||
          isForgotPasswordConfirm ||
          isOnboarding ||
          isRegisterConfirm ||
          isCompleteProfile;

      if (!isLoggedIn) {
        if (!isPublicAuthRoute) {
          return hasShownOnboarding ? '/pre-auth' : '/onboarding';
        }
      } else {
        if (isPublicAuthRoute) {
          return '/homepage';
        }
      }

      return null;
    },

    routes: [
      // --- 1. TAM EKRAN SAYFALAR ---
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/pre-auth',
        builder: (context, state) => const PreAuthPage(),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CompleteProfilePage(
            prefillFirstName: extra?['firstName'] as String?,
            prefillLastName: extra?['lastName'] as String?,
          );
        },
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/forgot-password/confirm',
        redirect: (context, state) {
          final email = state.uri.queryParameters['email'];
          if (email == null || email.trim().isEmpty) {
            return '/forgot-password';
          }
          return null;
        },
        builder: (context, state) {
          final email = state.uri.queryParameters['email']!;
          return ForgotPasswordConfirmPage(email: email);
        },
      ),
      GoRoute(
        path: '/register/confirm',
        redirect: (context, state) {
          if (state.extra is! Map<String, dynamic>) return '/register';
          return null;
        },
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return RegisterConfirmPage(
            email: args['email'] as String,
            username: args['username'] as String,
            firstName: args['firstName'] as String,
            lastName: args['lastName'] as String,
            password: args['password'] as String,
            confirmPassword: args['confirmPassword'] as String,
          );
        },
      ),

      // Drawer içinden gidilen sayfalar
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/profile/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId'];
          if (userId == null || userId.isEmpty) {
            return const ProfilePage();
          }
          return ProfilePage(userId: userId);
        },
      ),
      GoRoute(
        path: '/profile/:userId/posts',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          if (extra == null) {
            return Scaffold(
              body: Center(
                child: Text(AppLocalizations.of(context)!.errorMissingData),
              ),
            );
          }

          final initialIndex = extra['initialIndex'] as int;
          final postsBloc = extra['postsBloc'] as PostsBloc;

          return UserPostsFeedPage(
            initialIndex: initialIndex,
            postsBloc: postsBloc,
          );
        },
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(path: '/plans', builder: (context, state) => const PlanPage()),
      GoRoute(
        path: '/communities',
        builder: (context, state) => const CommunitiesPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/my-garage',
        builder: (context, state) => const MyGaragePage(),
      ),
      GoRoute(
        path: '/ride-history',
        builder: (context, state) => const RideHistoryPage(),
      ),
      GoRoute(
        path: '/my-routes',
        builder: (context, state) => const MyRoutesPage(),
      ),
      GoRoute(
        path: '/track/:token',
        builder: (context, state) =>
            LiveTrackPage(token: state.pathParameters['token']!),
      ),
      GoRoute(
        path: '/ride-history/:id',
        builder: (context, state) {
          final ride = state.extra as RideEntity;
          return RideDetailPage(ride: ride);
        },
      ),
      GoRoute(path: '/help', builder: (context, state) => const HelpPage()),
      GoRoute(
        path: '/help-center',
        builder: (context, state) => const HelpPage(),
      ),
      GoRoute(
        path: '/webview',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final url = extra?['url'] as String? ?? '';
          final title = extra?['title'] as String?;
          return WebViewPage(url: url, title: title);
        },
      ),
      GoRoute(
        path: '/feedback',
        builder: (context, state) => const FeedbackPage(),
      ),
      GoRoute(
        path: '/blocked-users',
        builder: (context, state) => const BlockedUsersPage(),
      ),
      GoRoute(
        path: '/security',
        builder: (context, state) => const SecurityPage(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: '/delete-account',
        builder: (context, state) => const DeleteAccountPage(),
      ),
      // Donmuş veya silinmek üzere olan hesapla giriş yapıldığında buraya düşülür.
      GoRoute(
        path: '/account-restore',
        builder: (context, state) => const AccountRestorePage(),
      ),

      // Homepage topbarından  gidilen sayfalar
      GoRoute(
        path: '/messages',
        builder: (context, state) => const ConversationsPage(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/chat/:userId',
        builder: (context, state) {
          final userIdString = state.pathParameters['userId'];
          final userId = int.tryParse(userIdString ?? '0') ?? 0;
          final firstName = state.uri.queryParameters['firstName'] ?? '';
          final lastName = state.uri.queryParameters['lastName'] ?? '';
          final username = state.uri.queryParameters['username'] ?? '';
          final profileImageUrl = state.uri.queryParameters['profileImageUrl'];

          return ChatPage(
            otherUserId: userId,
            firstName: firstName,
            lastName: lastName,
            username: username,
            profileImageUrl: profileImageUrl,
          );
        },
      ),

      // Profile Jots Tabından açılan sayfa
      GoRoute(
        path: '/create_jots',
        builder: (context, state) => BlocProvider(
          create: (context) => sl<JotsBloc>(),
          child: const CreateJotsPage(),
        ),
      ),

      // Arkadaşlık sayfası
      GoRoute(
        path: '/friends',
        builder: (context, state) => const FriendsPage(),
      ),
      GoRoute(
        path: '/friends/:userId',
        builder: (context, state) {
          final userId = int.tryParse(state.pathParameters['userId'] ?? '');
          if (userId == null) {
            return const FriendsPage();
          }
          return FriendsPage(targetUserId: userId);
        },
      ),

      // Top level add post (Fullscreen)
      GoRoute(
        path: '/add_post',
        builder: (context, state) => const AddPostPage(),
      ),

      GoRoute(
        path: '/prepare_media',
        redirect: (context, state) {
          final hasExtraFile = state.extra is File;
          final pathParam = state.uri.queryParameters['path'];
          final hasPathParam = pathParam != null && pathParam.trim().isNotEmpty;

          if (!hasExtraFile && !hasPathParam) {
            return '/homepage';
          }
          return null;
        },
        builder: (context, state) {
          final file = state.extra is File
              ? state.extra as File
              : File(state.uri.queryParameters['path']!);
          return PrepareMediaPage(imageFile: file);
        },
      ),

      // --- 2. BOTTOM BARLI SAYFALAR ---
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          // Provide GLOBAL Blocs lazily so startup does not instantiate
          // communication stacks before they are actually used.
          return MultiBlocProvider(
            providers: [
              BlocProvider.value(value: sl<GroupRideBloc>()),
              BlocProvider.value(value: sl<VoiceSessionBloc>()),
            ],
            child: BottomBarWrapper(navigationShell: navigationShell),
          );
        },
        branches: [
          // Şube 1: Ana Sayfa
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/homepage',
                builder: (context, state) => const HomePageWithDrawer(),
              ),
            ],
          ),
          // Şube 2: Rotalar (paylaşılan rotalar — eski Keşfet'in yerine)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/routes',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<RoutesFeedBloc>(),
                  child: const RoutesPage(),
                ),
                routes: [
                  // Kullanıcı arama (eski Keşfet'ten taşındı — aynı sayfa).
                  // parentNavigatorKey: anasayfadaki "Arkadaş Ekle" butonu da
                  // buraya push eder — başka branch'ten shell içi route push
                  // etmek siyah ekran verir, root'ta full-screen açılmalı.
                  GoRoute(
                    path: 'user-search',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => BlocProvider(
                      create: (context) => sl<DiscoverBloc>(),
                      child: const DiscoverSearchPage(),
                    ),
                  ),
                  // GPX önizleme. extra: GpxDocument.
                  // DİKKAT: ':routeId' her segmenti yakaladığı için bu route
                  // ondan ÖNCE tanımlanmalı; sonra gelirse asla eşleşmez.
                  // parentNavigatorKey: tam ekran MapWidget, alt bar üstünde.
                  GoRoute(
                    path: 'gpx-preview',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => GpxPreviewPage(
                      document: state.extra as GpxDocument,
                    ),
                  ),
                  // Rota detayı. extra: SharedRouteEntity (kapağı anında
                  // çizmek için, opsiyonel — tam veri bloc ile gelir).
                  // parentNavigatorKey: Rotalarım (/my-routes) ve sürüş detayı
                  // (/ride-history/:id) root navigator'da yaşar; oradan shell
                  // branch'ine push siyah ekrana düşürüyordu ("Rotayı Gör").
                  GoRoute(
                    path: ':routeId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final id = int.tryParse(
                            state.pathParameters['routeId'] ?? '',
                          ) ??
                          0;
                      final summary = state.extra is SharedRouteEntity
                          ? state.extra as SharedRouteEntity
                          : null;
                      return BlocProvider(
                        create: (_) => sl<RouteDetailBloc>()
                          ..add(RouteDetailRequested(id)),
                        child: RouteDetailPage(routeId: id, summary: summary),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          // Şube 3: Harita (YENİLENDİ)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => BlocProvider(
                  create: (context) => sl<MapBloc>(),
                  child: const MapPage(),
                ),
              ),
            ],
          ),
          // Şube 4: İletişim (YENİLENDİ)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/communication',
                builder: (context, state) =>
                    const AppBlocListener(child: CommunicationPage()),
                routes: [
                  GoRoute(
                    path: 'create-group-ride',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const CreateGroupRide(),
                  ),
                  // Rota planlayıcı (grup sürüşü oluştururken başlangıç+hedef+
                  // durak+alternatif seç). extra: RoutePlannerArgs (opsiyonel).
                  // Sonuç: RoutePlanResult (Navigator.pop ile döner).
                  // parentNavigatorKey: kabuğun üstünde full-screen aç → alt
                  // navigasyon barı "Bu rotayı kullan" FAB'ını kapatmasın.
                  GoRoute(
                    path: 'route-planner',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => sl<MapBloc>(),
                      child: MapPage(
                        plannerArgs: state.extra is RoutePlannerArgs
                            ? state.extra as RoutePlannerArgs
                            : const RoutePlannerArgs(),
                      ),
                    ),
                  ),
                  // Grup turlarını keşfet (search + nearby)
                  GoRoute(
                    path: 'discover',
                    builder: (context, state) => BlocProvider(
                      create: (_) => sl<DiscoverRidesBloc>(),
                      child: const DiscoverRidesPage(),
                    ),
                  ),
                  // Tur detayı (grup dışı kullanıcı görünümü + katıl).
                  // extra: GroupRideSummary (header'ı anında çizmek için, opsiyonel).
                  // parentNavigatorKey: anasayfa feed'indeki grup sürüşü postu
                  // da buraya push eder — cross-branch push root'ta açılmalı.
                  GoRoute(
                    path: 'ride-detail/:rideId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final rideId =
                          int.tryParse(state.pathParameters['rideId'] ?? '') ?? 0;
                      final summary = state.extra is GroupRideSummary
                          ? state.extra as GroupRideSummary
                          : null;
                      return BlocProvider(
                        create: (_) => sl<RideDetailBloc>()
                          ..add(RideDetailRequested(rideId)),
                        child: GroupRideDetailPage(
                          rideId: rideId,
                          summary: summary,
                        ),
                      );
                    },
                  ),
                  // GroupPage'i buraya 'child' (alt rota) olarak ekle.
                  // parentNavigatorKey: root — tam ekran grup yönetim/sohbet
                  // sayfası (alt bar gerektirmez) ve root-nav'daki ride-detail'den
                  // ("Turu Yönet") push edilince branch navigator'ın GlobalKey'i
                  // iki kez kurulup "GlobalKey used multiple times" çökmesi olmasın.
                  GoRoute(
                    path: 'group-page', // başında / yok dikkat
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) {
                      final args = resolveGroupRideArgs(state);
                      if (args == null) {
                        return '/communication';
                      }
                      return null;
                    },
                    builder: (context, state) {
                      final args = resolveGroupRideArgs(state)!;
                      return groupPageWithBlocs(args);
                    },
                  ),
                  GoRoute(
                    path: 'group-page/:rideId',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) {
                      final args = resolveGroupRideArgs(state);
                      if (args == null) {
                        return '/communication';
                      }
                      return null;
                    },
                    builder: (context, state) {
                      final args = resolveGroupRideArgs(state)!;
                      return groupPageWithBlocs(args);
                    },
                  ),
                  GoRoute(
                    path: 'group-page/session/:sessionId',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) {
                      final args = resolveGroupRideArgs(state);
                      if (args == null) {
                        return '/communication';
                      }
                      return null;
                    },
                    builder: (context, state) {
                      final args = resolveGroupRideArgs(state)!;
                      return groupPageWithBlocs(args);
                    },
                  ),
                  // invite ve group-settings, root-nav'daki GroupPage'in
                  // ÜSTÜNDEN push ediliyor. Shell branch'inde bırakılırlarsa
                  // go_router branch navigator'a ikinci kez '/communication'
                  // sayfasını koyar ve aynı pageKey iki kez üretilir →
                  // "Failed assertion: !keyReservation.contains(key)". Bir üst
                  // sayfa root'ta olduğunda alt sayfası da root'ta olmalı.
                  GoRoute(
                    path: 'invite',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) {
                      final args = InviteArgs.fromExtra(state.extra);
                      if (args == null || !args.isValid) {
                        return '/communication';
                      }
                      return null;
                    },
                    builder: (context, state) {
                      final args = InviteArgs.fromExtra(state.extra)!;
                      return withGroupBlocs(InvitePage(args: args));
                    },
                  ),
                  // Tur rotasının salt-okunur önizlemesi. Kendi haritasını
                  // kullanır; harita sekmesinin routing state'ine dokunmaz, bu
                  // yüzden rota sayfa kapanınca hiçbir yerde asılı kalmaz.
                  GoRoute(
                    path: 'route-preview',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) =>
                        RideRoutePreviewArgs.fromExtra(state.extra) == null
                        ? '/communication'
                        : null,
                    builder: (context, state) {
                      final args = RideRoutePreviewArgs.fromExtra(state.extra)!;
                      return RideRoutePreviewPage(
                        args: args,
                        // Navigasyon isteği: rota harita sekmesine ancak burada
                        // ve "geçici" olarak taşınır (label ile bağlam şeridi).
                        onStartNavigation: () {
                          mapRoutePreloadNotifier.value = RoutePlannerArgs(
                            start: LocationEntity(
                              point: Point(
                                coordinates: Position(
                                  args.startLng,
                                  args.startLat,
                                ),
                              ),
                              label: args.startLabel,
                            ),
                            end: LocationEntity(
                              point: Point(
                                coordinates: Position(args.endLng, args.endLat),
                              ),
                              label: args.endLabel,
                            ),
                            corridor: RouteGeometry.corridorFromEncoded(
                              args.geometry,
                            ),
                            label: args.title,
                          );
                          context.go('/map');
                        },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'group-settings',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) {
                      final args = GroupRideArgs.fromExtra(state.extra);
                      if (args == null || !args.isValid) {
                        return '/communication';
                      }
                      return null;
                    },
                    builder: (context, state) {
                      final args = GroupRideArgs.fromExtra(state.extra)!;
                      return withGroupBlocs(GroupSettings(data: args));
                    },
                  ),
                  // Grup sohbeti — GroupPage'in ÜSTÜNDEN root-nav'da açılır
                  // (invite/group-settings ile aynı gerekçe, bkz. yukarıdaki not).
                  GoRoute(
                    path: 'group-chat',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) {
                      final extra = state.extra;
                      final rideId = extra is Map ? extra['rideId'] : null;
                      return (rideId is int && rideId > 0)
                          ? null
                          : '/communication';
                    },
                    builder: (context, state) {
                      final extra = state.extra as Map;
                      return GroupRideChatPage(
                        rideId: extra['rideId'] as int,
                        rideTitle: extra['title'] as String?,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
