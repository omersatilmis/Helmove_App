import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../group_ride/presentation/live_ride/live_ride_controller.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/l10n/app_localizations.dart';

import 'group_page/dialogs/group_page_actions.dart';
import 'group_page/sections/group_footer_section.dart';
import 'group_page/sections/group_header_section.dart';
import 'group_page/sections/group_lifecycle_section.dart';
import 'group_page/sections/group_participants_section.dart';
import 'group_page/sections/join_requests_section.dart';
import 'group_page/sections/voice_control_bar.dart';
import '../../../../core/services/connectivity_watcher_service.dart';

// --- BACKEND BLOC & ENTITY İMPORTLARI ---
import '../../../voice_session/domain/entities/voice_session_entity.dart';

import '../../../voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../../voice_session/presentation/bloc/voice_session_event.dart';
import '../../../voice_session/presentation/bloc/voice_session_state.dart';
import '../../../group_ride/domain/entities/group_ride_entity.dart';
import '../../../group_ride/presentation/bloc/group_ride_bloc.dart';
import '../../../group_ride/presentation/bloc/group_ride_event.dart';
import '../../../group_ride/presentation/bloc/group_ride_state.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point, Position;

import 'package:helmove/core/utils/map_route_preload_notifier.dart';
import 'package:helmove/core/utils/polyline_codec.dart';
import 'package:helmove/core/utils/route_geometry.dart';
import 'package:helmove/features/communication/presentation/models/invite_args.dart';
import 'package:helmove/features/group_ride/presentation/models/group_ride_args.dart';
import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/features/map/presentation/models/route_planner_args.dart';
import '../../../../core/navigation/base_navigation_args.dart';
import '../../../../core/mixins/navigation_guard_mixin.dart';
import '../../../attendance_management/domain/entities/group_role.dart';

class GroupPage extends StatefulWidget {
  final GroupRideArgs data;

  const GroupPage({super.key, required this.data});

  @override
  State<GroupPage> createState() => _GroupPageState();
}

class _GroupPageState extends State<GroupPage>
    with NavigationGuardMixin<GroupPage> {
  static const Duration _refreshCooldown = Duration(milliseconds: 1500);
  @override
  BaseNavigationArgs? get args => widget.data;

  // --- BACKEND STATE ---
  VoiceSessionEntity? _sessionDetails;
  GroupRideEntity? _rideDetails;
  int? _resolvedRideId;
  bool _isLoadingSession = false;
  bool _isLoadingRide = false;
  bool _isResolvingRideId = false;
  StreamSubscription<ConnectionStatus>? _connectivityWatcherSub;
  Timer? _refreshCooldownTimer;
  bool _isRefreshDisabled = false;
  String? _lastVoiceErrorMessage;
  String? _lastVoiceInfoMessage;
  bool _didNavigateAway = false;

  @override
  void initState() {
    super.initState();
    unawaited(di.ensureCommunicationRuntimeStarted());

    final hasRideId = widget.data.rideId > 0;
    final hasSessionId = (widget.data.sessionId ?? 0) > 0;
    if (!hasRideId && !hasSessionId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final l10n = AppLocalizations.of(context);
        if (l10n != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('${l10n.errorPrefix}: ${l10n.invalidGroupId}')));
        }
        context.pop();
      });
      return;
    }

    _isResolvingRideId = !hasRideId && hasSessionId;
    _isLoadingRide = true;

    context.read<GroupRideBloc>().add(
      InitializeGroupRideEvent(
        rideId: widget.data.rideId,
        sessionId: widget.data.sessionId,
      ),
    );

    if (hasSessionId) {
      _loadSessionDetails();
    }
    _initConnectivityWatcher();
  }

  int get _effectiveRideId =>
      _resolvedRideId ?? _rideDetails?.id ?? widget.data.rideId;

  void _loadSessionDetails() {
    if (!mounted) return;
    final sessionId =
        _sessionDetails?.id ?? widget.data.sessionId ?? _rideDetails?.sessionId;
    if (sessionId == null || sessionId <= 0) {
      setState(() => _isLoadingSession = false);
      // Valid case: there may be no session yet, just a ride.
      return;
    }

    setState(() => _isLoadingSession = true);
    final voiceBloc = context.read<VoiceSessionBloc>();
    if (voiceBloc.isClosed) return;

    // Bloc bu session'ın detayını zaten tutuyorsa hemen göster. State
    // Equatable olduğu için fetch aynı veriyi getirirse emit bastırılır,
    // BlocListener hiç tetiklenmez ve spinner sonsuza kadar takılı kalırdı.
    final currentState = voiceBloc.state;
    if (currentState.session?.id == sessionId &&
        currentState.status == VoiceSessionStatus.detailsLoaded) {
      setState(() {
        _sessionDetails = currentState.session;
        _isLoadingSession = false;
      });
    }

    // [ODA MODELİ] Oda detayını çek ama sese OTOMATİK bağlanma. skipIntercomAttach
    // niyet beyanı; bloc ayrıca _hasJoinedVoice ile attach'i kapalı tutar.
    voiceBloc.add(
      GetVoiceSessionDetailsEvent(
        sessionId,
        force: true,
        immediate: true,
        skipIntercomAttach: true,
      ),
    );
  }

  void _loadRideDetails() {
    if (!mounted) return;
    final rideId = _effectiveRideId;
    if (rideId <= 0) {
      return;
    }
    setState(() => _isLoadingRide = true);
    final rideBloc = context.read<GroupRideBloc>();
    if (rideBloc.isClosed) return;
    rideBloc.add(LoadGroupRideDetailsEvent(rideId, force: true));
  }

  void _handleInvite() {
    // _sessionDetails varsa önce onu kullan (oda yeni kurulduysa widget.data henüz güncel olmayabilir)
    final sessionId = _sessionDetails?.id ?? widget.data.sessionId;
    if (sessionId == null || sessionId <= 0) {
      final l10n = AppLocalizations.of(context);
      if (l10n != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.noValidVoiceSessionFound),
          ),
        );
      }
      return;
    }

    // rideId + başlık da taşınır: davet ekranındaki "Feed'de Paylaş" aksiyonu
    // turu post olarak paylaşmak için bunlara ihtiyaç duyar.
    context.push(
      '/communication/invite',
      extra: InviteArgs(
        sessionId: sessionId,
        rideId: widget.data.rideId > 0 ? widget.data.rideId : null,
        rideTitle: widget.data.groupName,
      ),
    );
  }

  /// Grup rotasını harita sekmesine ROUTING STATE olarak taşır — böylece
  /// haritada yalnızca dekoratif bir çizgi değil, üzerinden navigasyon
  /// başlatılabilen gerçek bir rota oluşur ("Başlat" butonu görünür).
  ///
  /// Köprü `mapRoutePreloadNotifier`; Rotalarım → "Haritada Aç" ile aynı
  /// desen (planlama moduna girmez, bkz. my_routes_page.dart).
  void _openRideOnMap() {
    final ride = _rideDetails;
    if (ride == null) {
      // Detay henüz gelmedi — en azından haritayı aç (eski davranış).
      context.go('/map');
      return;
    }

    // Kayıtlı güzergâhı koru: geometriden şekil-koruyan ara noktalar örnekle
    // ki Directions organizatörün planladığı yoldan sapmasın.
    var corridor = const <Point>[];
    final geometry = ride.routeGeometry;
    if (geometry != null && geometry.isNotEmpty) {
      final decoded = PolylineCodec.decode(geometry);
      if (decoded.length > 2) {
        corridor = RouteGeometry.corridorFrom(decoded);
      }
    }

    mapRoutePreloadNotifier.value = RoutePlannerArgs(
      start: LocationEntity(
        point: Point(
          coordinates: Position(ride.startLongitude, ride.startLatitude),
        ),
        label: ride.startLocation,
      ),
      end: LocationEntity(
        point: Point(
          coordinates: Position(ride.endLongitude, ride.endLatitude),
        ),
        label: ride.endLocation,
      ),
      corridor: corridor,
    );
    context.go('/map');
  }

  Future<void> _handleOpenSettings() async {
    await context.push('/communication/group-settings', extra: widget.data);
  }

  void _handleBack() {
    if (widget.data.forceBackToCommunication) {
      context.go('/communication');
      return;
    }
    context.pop();
  }

  void _handleRefresh() {
    if (_isRefreshDisabled) {
      return;
    }

    setState(() => _isRefreshDisabled = true);
    _refreshCooldownTimer?.cancel();
    _refreshCooldownTimer = Timer(_refreshCooldown, () {
      if (mounted) {
        setState(() => _isRefreshDisabled = false);
      }
    });

    _loadRideDetails();
    _loadSessionDetails();
  }

  int? _validatedSessionId({bool showMessage = false}) {
    // _sessionDetails varsa önce onu kullan, fallback olarak widget.data,
    // son çare ride detayındaki sessionId (push notification rideId-only rotası)
    final sessionId =
        _sessionDetails?.id ?? widget.data.sessionId ?? _rideDetails?.sessionId;
    final isValid = sessionId != null && sessionId > 0;
    if (!isValid && showMessage) {
      final l10n = AppLocalizations.of(context);
      if (l10n != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.voiceSessionUnavailableOnlyRide,
            ),
          ),
        );
      }
    }
    return isValid ? sessionId : null;
  }

  void _initConnectivityWatcher() {
    // ConnectivityWatcher generic "disconnected" state emits for internet loss.
    // However, IntercomEngine has its own robustness (60s TTL).
    // We let IntercomEngine handle the reconnection logic instead of
    // effectively kicking the user out immediately via the UI.
    //
    // _connectivityWatcherSub = sl<ConnectivityWatcherService>().statusStream
    //     .listen((status) {
    //       if (status.type == ConnectionStatusType.failed) {
    //         _handleSessionTimeout();
    //       }
    //     });
  }

  void _handleToggleMic() {
    context.read<VoiceSessionBloc>().add(const ToggleMicrophoneEvent());
  }

  /// [ODA MODELİ] Kullanıcı bilinçli olarak ses kanalına katılır.
  void _handleJoinVoice() {
    context.read<VoiceSessionBloc>().add(const JoinVoiceChannelEvent());
  }

  /// [ODA MODELİ] Sesten ayrıl ama odada kal.
  void _handleLeaveVoice() {
    context.read<VoiceSessionBloc>().add(const DisconnectFromLiveKitEvent());
  }

  /// Mevcut kullanıcı bu turun organizatörü mü (katılım isteklerini yönetebilir).
  bool _isRideOrganizer(int? currentUserId) =>
      _rideDetails != null &&
      currentUserId != null &&
      _rideDetails!.adminId == currentUserId &&
      _effectiveRideId > 0;

  bool _canAccessSettings(int? currentUserId) {
    if (currentUserId == null || _sessionDetails == null) return false;

    // Admin her zaman erişebilir
    if (_sessionDetails!.adminId == currentUserId) return true;

    // Participant listesinden current user'ı bul ve role'ünü kontrol et
    final currentParticipant = _sessionDetails!.participants
        .where((p) => p.userId == currentUserId)
        .firstOrNull;

    if (currentParticipant == null) return false;

    // Admin veya Captain ise erişebilir
    return currentParticipant.role == GroupRole.admin ||
        currentParticipant.role == GroupRole.captain;
  }

  // --- UI ACTIONS ---
  void _acceptInvite() {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;
    context.read<VoiceSessionBloc>().add(
      AcceptVoiceSessionInviteEvent(sessionId),
    );
  }

  void _rejectInvite() {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;
    context.read<VoiceSessionBloc>().add(
      RejectVoiceSessionInviteEvent(sessionId),
    );
    _exitGroupPage(message: 'Davet reddedildi');
  }

  void _kickUser(int targetUserId, String userName) {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;

    GroupPageActions.kickUser(
      context: context,
      sessionId: sessionId,
      targetUserId: targetUserId,
      userName: userName,
    );
  }

  void _muteUser(int targetUserId, String userName) {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;

    GroupPageActions.muteUser(
      context: context,
      sessionId: sessionId,
      targetUserId: targetUserId,
      userName: userName,
    );
  }

  // Transfer Captain (oturum liderliği)
  void _transferHost(int targetUserId, String userName) {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;

    GroupPageActions.transferHost(
      context: context,
      sessionId: sessionId,
      targetUserId: targetUserId,
      userName: userName,
    );
  }

  void _promoteUser(int targetUserId, String userName) {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;
    GroupPageActions.promoteUser(
      context: context,
      sessionId: sessionId,
      targetUserId: targetUserId,
      userName: userName,
    );
  }

  void _demoteUser(int targetUserId, String userName) {
    final sessionId = _validatedSessionId(showMessage: true);
    if (sessionId == null) return;
    GroupPageActions.demoteUser(
      context: context,
      sessionId: sessionId,
      targetUserId: targetUserId,
      userName: userName,
    );
  }

  void _showLeaveDialog() {
    final rideId = _effectiveRideId;
    if (rideId <= 0) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.preparingRideInfo)),
      );
      return;
    }
    final sessionId = _sessionDetails?.id ?? widget.data.sessionId;
    GroupPageActions.showLeaveDialog(
      context: context,
      sessionDetails: _sessionDetails,
      rideId: rideId,
      sessionId: sessionId,
    );
  }

  void _exitGroupPage({String? message, Color? backgroundColor}) {
    if (!mounted || _didNavigateAway) return;
    _didNavigateAway = true;

    // Gruptan çıkış / sürüş bitti → canlı katmanı kapat.
    di.sl<LiveRideController>().stop();

    final trimmedMessage = message?.trim();
    if (trimmedMessage != null && trimmedMessage.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trimmedMessage),
          backgroundColor: backgroundColor,
        ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.data.forceBackToCommunication) {
        context.go('/communication');
        return;
      }
      if (Navigator.of(context).canPop()) {
        context.pop(true);
      } else {
        context.go('/communication');
      }
    });
  }

  Widget _buildInviteBanner(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mail_rounded,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bu grup sürüşüne davet edildin',
                  style: TextStyle(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _acceptInvite,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Kabul Et'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _rejectInvite,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Reddet'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentUserId = context.select<VoiceSessionBloc, int?>(
      (bloc) => bloc.state.currentUserId,
    );
    final showSettingsButton = _canAccessSettings(currentUserId);

    // Lokal kullanıcı bu session'a sadece davetliyse kabul/reddet banner'ı
    // göster. Bloc state'inden okunur: kabulde optimistic update
    // ('Invited'→'Accepted') banner'ı beklemeden gizler.
    final isLocalUserInvited = context.select<VoiceSessionBloc, bool>((bloc) {
      final session = bloc.state.session;
      final uid = bloc.state.currentUserId;
      if (session == null || uid == null) return false;
      final me = session.participants
          .where((p) => p.userId == uid)
          .firstOrNull;
      return me?.status == 'Invited';
    });


    final isHydrated = _effectiveRideId > 0 && _rideDetails != null;
    final showResolvingLoader = _isResolvingRideId || !isHydrated;

    return PopScope(
      canPop: !widget.data.forceBackToCommunication,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && widget.data.forceBackToCommunication && mounted) {
          context.go('/communication');
        }
      },
      child: MultiBlocListener(
        listeners: [
          BlocListener<VoiceSessionBloc, VoiceSessionState>(
            listenWhen: (previous, current) {
              return previous.status != current.status ||
                  previous.message != current.message ||
                  previous.session != current.session ||
                  previous.rtcStatus != current.rtcStatus ||
                  previous.isLiveKitConnected != current.isLiveKitConnected ||
                  previous.isMicOn != current.isMicOn ||
                  previous.isInVoiceChannel != current.isInVoiceChannel ||
                  previous.activeSpeakers != current.activeSpeakers ||
                  previous.liveKitError != current.liveKitError;
            },
            listener: (context, state) {
              // Session her değiştiğinde yerel mirror'ı güncelle: detay yüklendi
              // VEYA realtime katılımcı delta'sı (ayrıldı/katıldı/disconnected).
              // Önceden yalnız detailsLoaded'da güncelleniyordu → ayrılan
              // katılımcının 'Left' delta'sı listeye yansımıyor, kartı ve
              // üstündeki yeşil online göstergesi takılı kalıyordu.
              if (state.session != null && state.session != _sessionDetails) {
                setState(() {
                  _sessionDetails = state.session;
                  if (state.status == VoiceSessionStatus.detailsLoaded) {
                    _isLoadingSession = false;
                  }
                });
              } else if (state.status == VoiceSessionStatus.detailsLoaded) {
                setState(() => _isLoadingSession = false);
              }

              if (state.status == VoiceSessionStatus.error &&
                  state.message != null) {
                final errorMessage = state.message!.trim();
                if (errorMessage.isNotEmpty &&
                    _lastVoiceErrorMessage != errorMessage) {
                  _lastVoiceErrorMessage = errorMessage;
                  if (!_didNavigateAway) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${l10n.errorPrefix}: $errorMessage'),
                        backgroundColor: colorScheme.error,
                      ),
                    );
                  }
                }
                setState(() => _isLoadingSession = false);
              }

              if (state.status == VoiceSessionStatus.left) {
                _exitGroupPage();
              }

              if (state.message != null &&
                  state.status != VoiceSessionStatus.error &&
                  state.status != VoiceSessionStatus.loading) {
                final infoMessage = state.message!.trim();
                final shouldShowInfoMessage =
                    infoMessage.isNotEmpty &&
                    _lastVoiceInfoMessage != infoMessage;
                if (shouldShowInfoMessage) {
                  _lastVoiceInfoMessage = infoMessage;
                  if (!_didNavigateAway) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(infoMessage),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
                setState(() => _isLoadingSession = false);
              } else if (state.status == VoiceSessionStatus.loading ||
                  state.status == VoiceSessionStatus.error) {
                _lastVoiceInfoMessage = null;
              }

              // High-frequency state variables are built reactively via BlocBuilders below

              if (state.liveKitError != null && !_didNavigateAway) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${l10n.liveKitErrorPrefix}: ${state.liveKitError}'),
                    backgroundColor: colorScheme.error,
                  ),
                );
              }
            },
          ),
          BlocListener<GroupRideBloc, GroupRideState>(
            listener: (context, state) {
              if (_didNavigateAway) return;

              if (state is GroupRideResolvingId) {
                if (state.sessionId == widget.data.sessionId) {
                  setState(() {
                    _isResolvingRideId = true;
                    _isLoadingRide = true;
                  });
                }
              } else if (state is GroupRideSuccess) {
                setState(() {
                  _rideDetails = state.ride;
                  _resolvedRideId = state.ride.id;
                  _isResolvingRideId = false;
                  _isLoadingRide = false;
                });
                // Push notification rotası sadece rideId taşıyor; session
                // detayı ride üzerinden çözülünce yükle (davet banner'ı ve
                // katılımcı listesi için gerekli).
                if (_sessionDetails == null &&
                    (state.ride.sessionId ?? 0) > 0 &&
                    !_isLoadingSession) {
                  _loadSessionDetails();
                }
                // Canlı konum + ortak rota katmanını aktif et.
                di.sl<LiveRideController>().start(
                  state.ride.id,
                  organizerId: state.ride.adminId,
                );
              } else if (state is GroupRideDeleted) {
                final rideId = _effectiveRideId;
                if (state.rideId == null || state.rideId == rideId) {
                  context.read<VoiceSessionBloc>().add(
                    const TeardownVoiceSessionLocalEvent(),
                  );
                  _exitGroupPage(
                    message: l10n.groupRideTerminated,
                    backgroundColor: Colors.green,
                  );
                }
              } else if (state is GroupRideTerminated) {
                final rideId = _effectiveRideId;
                if (state.rideId == null || state.rideId == rideId) {
                  context.read<VoiceSessionBloc>().add(
                    const TeardownVoiceSessionLocalEvent(),
                  );
                  setState(() => _isLoadingRide = false);
                  _exitGroupPage(
                    message: l10n.rideTerminatedByOrganizer,
                    backgroundColor: colorScheme.error,
                  );
                }
              } else if (state is GroupRideLeft) {
                final rideId = _effectiveRideId;
                if (state.rideId == null || state.rideId == rideId) {
                  context.read<VoiceSessionBloc>().add(
                    const TeardownVoiceSessionLocalEvent(),
                  );

                  setState(() => _isLoadingRide = false);
                  _exitGroupPage(message: l10n.leftGroup);
                }
              } else if (state is GroupRideStatusChanged) {
                if (!_didNavigateAway) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } else if (state is GroupRideFailure) {
                setState(() {
                  _isResolvingRideId = false;
                  _isLoadingRide = false;
                });
                if (!_didNavigateAway) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${l10n.errorPrefix}: ${state.message}'),
                      backgroundColor: colorScheme.error,
                    ),
                  );
                }
              }
            },
          ),
        ],
        child: AppBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Column(
                children: [
                  // Redundant local banner removed (it's now in ConnectionStatusOverlay)
                  Expanded(
                    child: Stack(
                      children: [
                        AnimatedOpacity(
                          opacity: showResolvingLoader ? 0.0 : 1.0,
                          duration: const Duration(milliseconds: 280),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BlocBuilder<VoiceSessionBloc, VoiceSessionState>(
                                  buildWhen: (previous, current) =>
                                      previous.rtcStatus != current.rtcStatus ||
                                      previous.isInVoiceChannel != current.isInVoiceChannel ||
                                      previous.session != current.session,
                                  builder: (context, voiceState) {
                                    return GroupHeaderSection(
                                      data: widget.data,
                                      rideDetails: _rideDetails,
                                      sessionDetails: voiceState.session,
                                      isLoadingRide: _isLoadingRide,
                                      rtcStatus: voiceState.rtcStatus,
                                      isInVoice: voiceState.isInVoiceChannel,
                                      onBack: _handleBack,
                                    );
                                  },
                                ),
                                GroupLifecycleSection(
                                  rideDetails: _rideDetails,
                                  currentUserId: currentUserId,
                                ),
                                if (isLocalUserInvited) ...[
                                  _buildInviteBanner(colorScheme),
                                  const SizedBox(height: 16),
                                ],
                                BlocBuilder<VoiceSessionBloc, VoiceSessionState>(
                                  buildWhen: (previous, current) =>
                                      previous.session != current.session ||
                                      previous.activeSpeakers != current.activeSpeakers ||
                                      previous.participantQualities != current.participantQualities ||
                                      previous.isMicOn != current.isMicOn ||
                                      previous.isInVoiceChannel != current.isInVoiceChannel,
                                  builder: (context, voiceState) {
                                    return GroupParticipantsSection(
                                      data: widget.data,
                                      sessionDetails: voiceState.session,
                                      isLoadingSession: _isLoadingSession,
                                      currentUserId: currentUserId,
                                      showSettingsButton: showSettingsButton,
                                      activeSpeakers: voiceState.activeSpeakers.toSet(),
                                      participantQualities: voiceState.participantQualities,
                                      isCurrentUserMicOn: voiceState.isMicOn,
                                      isInVoice: voiceState.isInVoiceChannel,
                                      onToggleMic: _handleToggleMic,
                                      onRefresh: _isRefreshDisabled
                                          ? null
                                          : _handleRefresh,
                                      onInvite: _handleInvite,
                                      onSettings: _handleOpenSettings,
                                      onKickUser: _kickUser,
                                      onMuteUser: _muteUser,
                                      onTransferHost: _transferHost,
                                      onPromote: _promoteUser,
                                      onDemote: _demoteUser,
                                      joinRequestsButton: _isRideOrganizer(
                                        currentUserId,
                                      )
                                          ? JoinRequestsBadge(
                                              key: ValueKey(
                                                'join-requests-$_effectiveRideId',
                                              ),
                                              rideId: _effectiveRideId,
                                            )
                                          : null,
                                    );
                                  },
                                ),
                                if (_effectiveRideId > 0) ...[
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: _openRideOnMap,
                                      icon: const Icon(Icons.map_rounded),
                                      label: const Text('Haritada Göster'),
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (showResolvingLoader)
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  l10n.preparingGroupInfo,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  // [ODA MODEL] Ses kontrol barı — her zaman erişilebilir.
                  BlocBuilder<VoiceSessionBloc, VoiceSessionState>(
                    buildWhen: (previous, current) =>
                        previous.isInVoiceChannel != current.isInVoiceChannel ||
                        previous.isMicOn != current.isMicOn ||
                        previous.rtcStatus != current.rtcStatus ||
                        previous.activeSpeakers != current.activeSpeakers,
                    builder: (context, voiceState) {
                      return VoiceControlBar(
                        isInVoiceChannel: voiceState.isInVoiceChannel,
                        isMicOn: voiceState.isMicOn,
                        rtcStatus: voiceState.rtcStatus,
                        activeSpeakerCount: voiceState.activeSpeakers.length,
                        onJoinVoice: _handleJoinVoice,
                        onLeaveVoice: _handleLeaveVoice,
                        onToggleMic: _handleToggleMic,
                      );
                    },
                  ),
                  GroupFooterSection(
                    colorScheme: colorScheme,
                    onLeave: _showLeaveDialog,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _connectivityWatcherSub?.cancel();
    _refreshCooldownTimer?.cancel();
    super.dispose();
  }
}
