import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../group_ride/presentation/live_ride/live_ride_controller.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/widgets/app_background.dart';
import 'package:helmove/l10n/app_localizations.dart';

import 'group_page/dialogs/group_page_actions.dart';
import 'group_page/sections/group_footer_section.dart';
import 'group_page/sections/group_header_section.dart';
import 'group_page/sections/group_lifecycle_section.dart';
import 'group_page/sections/group_participants_section.dart';
import 'group_page/sections/group_route_section.dart';
import 'group_page/sections/join_requests_section.dart';
import 'group_page/sections/voice_control_bar.dart';
import '../../../../core/services/connectivity_watcher_service.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/error/app_error_code_l10n.dart';
import '../../../../core/error/error_handler.dart';
import '../../../group_ride/data/api/group_ride_route_api.dart';
import '../../../friendship/domain/repositories/friendship_repository.dart';
import '../../../map/presentation/models/route_plan_result.dart';

// --- BACKEND BLOC & ENTITY İMPORTLARI ---
import '../../../voice_session/domain/entities/voice_session_entity.dart';

import '../../../voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../../voice_session/presentation/bloc/voice_session_event.dart';
import '../../../voice_session/presentation/bloc/voice_session_state.dart';
import '../../../group_ride/domain/entities/group_ride_entity.dart';
import '../../../group_ride/domain/entities/group_ride_status.dart';
import '../../../group_ride/presentation/bloc/group_ride_bloc.dart';
import '../../../group_ride/presentation/bloc/group_ride_event.dart';
import '../../../group_ride/presentation/bloc/group_ride_state.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point, Position;

import 'package:helmove/core/utils/map_route_preload_notifier.dart';
import 'package:helmove/core/utils/route_geometry.dart';
import 'package:helmove/features/communication/presentation/models/invite_args.dart';
import 'package:helmove/features/group_ride/presentation/models/group_ride_args.dart';
import 'package:helmove/features/group_ride/presentation/pages/ride_route_preview_page.dart';
import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/features/map/presentation/models/route_planner_args.dart';
import '../../../../core/navigation/base_navigation_args.dart';
import '../../../../core/mixins/navigation_guard_mixin.dart';
import '../../../attendance_management/domain/entities/group_role.dart';
import 'package:helmove/features/voice_session/presentation/voice_session_message_l10n.dart';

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

  /// Rota planlayıcıdan dönen plan sunucuya yazılıyor mu.
  final ValueNotifier<bool> _isSavingRoute = ValueNotifier<bool>(false);
  bool _isResolvingRideId = false;
  StreamSubscription<ConnectionStatus>? _connectivityWatcherSub;
  Timer? _refreshCooldownTimer;
  final ValueNotifier<bool> _isRefreshDisabled = ValueNotifier<bool>(false);
  String? _lastVoiceErrorMessage;
  String? _lastVoiceInfoMessage;
  bool _didNavigateAway = false;
  Set<int> _friendIds = const {};
  Set<int> _pendingFriendIds = const {};
  final Set<int> _sendingFriendIds = {};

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
    unawaited(_loadFriendshipState());
    _initConnectivityWatcher();
  }

  /// Grup ekranında tek seferde arkadaş ve gönderilmiş istek listesini çeker
  /// (katılımcı başına N+1 API çağrısı yapmamak için).
  Future<void> _loadFriendshipState() async {
    try {
      await di.initDeferredFeatures();
      final repo = sl<FriendshipRepository>();
      final friendsFuture = repo.getMyFriends();
      final sentFuture = repo.getSentRequests();
      final friendsResult = await friendsFuture;
      final sentResult = await sentFuture;
      if (!mounted) return;
      final nextFriends = <int>{};
      final nextPending = <int>{};
      friendsResult.fold(
        (_) {},
        (list) => nextFriends.addAll(list.map((f) => f.userId)),
      );
      sentResult.fold(
        (_) {},
        (list) => nextPending.addAll(
          list.map((r) => r.receiverId).whereType<int>(),
        ),
      );
      setState(() {
        _friendIds = nextFriends;
        _pendingFriendIds = nextPending;
      });
    } catch (_) {
      // Arkadaşlık durumu alınamazsa grup ekranı normal çalışmaya devam eder.
    }
  }

  Future<void> _handleSendFriendRequest(
    int targetUserId,
    String userName,
  ) async {
    if (_sendingFriendIds.contains(targetUserId) ||
        _friendIds.contains(targetUserId) ||
        _pendingFriendIds.contains(targetUserId)) {
      return;
    }

    setState(() => _sendingFriendIds.add(targetUserId));
    try {
      await di.initDeferredFeatures();
      final repo = sl<FriendshipRepository>();
      final result = await repo.sendFriendRequest(targetUserId, '');
      if (!mounted) return;
      result.fold(
        (failure) {
          final msg = failure.message.trim();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                msg.isNotEmpty ? msg : 'Arkadaşlık isteği gönderilemedi.',
              ),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        },
        (_) {
          setState(() {
            _pendingFriendIds = {..._pendingFriendIds, targetUserId};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$userName adlı kişiye arkadaşlık isteği gönderildi.'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: const Color(0xFF1F3D2B),
            ),
          );
        },
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Arkadaşlık isteği gönderilemedi.'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sendingFriendIds.remove(targetUserId));
      }
    }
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

  /// Canlı konum + ortak rota katmanını turun durumuna göre aç/kapat.
  ///
  /// Katman eskiden grup sayfası açılır açılmaz koşulsuz başlatılıyordu; bu
  /// yüzden sürüş günler sonra olsa bile harita sekmesinde ortak rota çizili
  /// kalıyordu (bkz. MapPage._renderSharedRoute → `_liveRide.isActive`).
  /// Canlı katman yalnızca tur fiilen sürerken (InProgress) anlamlı.
  void _syncLiveRideLayer(GroupRideEntity ride) {
    final liveRide = di.sl<LiveRideController>();
    final isLive = parseGroupRideStatus(ride.status).isLive;

    if (isLive) {
      unawaited(liveRide.start(ride.id, organizerId: ride.adminId));
    } else if (liveRide.activeRideId == ride.id) {
      // Tur bitti/iptal edildi/ertelendi → katmanı kapat, harita temizlensin.
      unawaited(liveRide.stop());
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Turun rotasını salt-okunur önizleme sayfasında açar.
  ///
  /// Rota artık doğrudan harita sekmesine yazılmıyor: sürüş günlerce sonra
  /// olsa bile harita sekmesinde asılı kalıyordu. Rota turun kendi ekranından
  /// incelenir; haritaya ancak önizlemedeki "Navigasyonu Başlat" ile ve geçici
  /// olarak taşınır (bkz. app_router `route-preview`).
  void _openRoutePreview() {
    final ride = _rideDetails;
    if (ride == null) {
      _showSnackBar(AppLocalizations.of(context)!.rideInfoNotLoaded);
      return;
    }

    context.push(
      '/communication/route-preview',
      extra: RideRoutePreviewArgs(
        title: ride.title,
        startLabel: ride.startLocation,
        endLabel: ride.endLocation,
        startLat: ride.startLatitude,
        startLng: ride.startLongitude,
        endLat: ride.endLatitude,
        endLng: ride.endLongitude,
        geometry: ride.routeGeometry,
        distanceMeters: ride.routeDistanceMeters,
        durationSeconds: ride.routeDurationSeconds,
      ),
    );
  }

  /// Rotayı doğrudan harita sekmesine taşır ve navigasyona hazırlar.
  /// Önizlemeyi atlamak isteyenler için kart üzerindeki kısayol.
  void _startRouteNavigation() {
    final ride = _rideDetails;
    if (ride == null) {
      _showSnackBar(AppLocalizations.of(context)!.rideInfoNotLoaded);
      return;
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
      // Kayıtlı güzergâhı koru: geometriden şekil-koruyan ara noktalar örnekle
      // ki Directions organizatörün planladığı yoldan sapmasın.
      corridor: RouteGeometry.corridorFromEncoded(ride.routeGeometry),
      label: ride.title,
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
    if (_isRefreshDisabled.value) {
      return;
    }

    _isRefreshDisabled.value = true;
    _refreshCooldownTimer?.cancel();
    _refreshCooldownTimer = Timer(_refreshCooldown, () {
      if (mounted) {
        _isRefreshDisabled.value = false;
      }
    });

    _loadRideDetails();
    _loadSessionDetails();
    unawaited(_loadFriendshipState());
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
    _exitGroupPage(message: AppLocalizations.of(context)!.inviteRejected);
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

  /// Rotasız oluşturulmuş tura rota ekler (organizatör).
  ///
  /// Rota planlayıcı tur oluşturma akışındakiyle aynı; dönen planı yalnızca
  /// rota alanlarına dokunan `/route` ucuna yazar (tam güncelleme ucu başlık ve
  /// tarih gibi alanları ezdiği için oradan yapılmaz).
  Future<void> _createRouteForRide() async {
    final rideId = _effectiveRideId;
    if (rideId <= 0 || _isSavingRoute.value) return;

    final plan = await context.push<RoutePlanResult>(
      '/communication/route-planner',
    );
    if (plan == null || !mounted) return;

    _isSavingRoute.value = true;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    try {
      // GroupRideRouteApi deferred kayıtta; sayfa açılışındaki
      // ensureCommunicationRuntimeStarted çağrısı unawaited olduğu için
      // burada hazır olduğundan emin oluyoruz.
      await di.initDeferredFeatures();
      await sl<GroupRideRouteApi>().setRoute(rideId, plan);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.routeSaved)));
      // Kart yeni rotayla çizilsin diye detayları tazele.
      context.read<GroupRideBloc>().add(
        LoadGroupRideDetailsEvent(rideId, force: true),
      );
    } catch (e) {
      if (!mounted) return;
      final exception = ErrorHandler.asAppException(e);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            exception.message.isNotEmpty
                ? exception.message
                : exception.code.text(l10n),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) _isSavingRoute.value = false;
    }
  }

  Widget _buildInviteBanner(ColorScheme colorScheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final primaryFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final primaryBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final primaryText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: primaryBorder.withValues(alpha: 0.65), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.mail_rounded, color: primaryText, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  l10n.invitedToGroupRide,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton.icon(
                    onPressed: _acceptInvite,
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: Text(
                      l10n.acceptAction,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: primaryFill,
                      foregroundColor: primaryText,
                      shape: StadiumBorder(
                        side: BorderSide(color: primaryBorder, width: 1),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton.icon(
                    onPressed: _rejectInvite,
                    icon: const Icon(Icons.close_rounded, size: 19),
                    label: Text(
                      l10n.reject,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.darkDangerSoftFill
                          : AppColors.lightDangerSoftFill,
                      foregroundColor: isDark
                          ? AppColors.darkDangerSoftText
                          : AppColors.lightDangerSoftText,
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

              if (state.status == VoiceSessionStatus.error) {
                final errorMessage =
                    state.messageText(l10n)?.trim() ?? '';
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

              if (state.status != VoiceSessionStatus.error &&
                  state.status != VoiceSessionStatus.loading) {
                final infoMessage = state.messageText(l10n)?.trim() ?? '';
                final shouldShowInfoMessage =
                    infoMessage.isNotEmpty &&
                    _lastVoiceInfoMessage != infoMessage;
                if (shouldShowInfoMessage) {
                  _lastVoiceInfoMessage = infoMessage;
                  if (!_didNavigateAway) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(infoMessage),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        backgroundColor: const Color(0xFF1F3D2B),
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
                _syncLiveRideLayer(state.ride);
              } else if (state is GroupRideDeleted) {
                final rideId = _effectiveRideId;
                if (state.rideId == null || state.rideId == rideId) {
                  context.read<VoiceSessionBloc>().add(
                    const TeardownVoiceSessionLocalEvent(),
                  );
                  _exitGroupPage(
                    message: l10n.groupRideTerminated,
                    backgroundColor: const Color(0xFF1F3D2B),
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
                  final message = switch (state.action) {
                    GroupRideStatusAction.started => l10n.rideStartedMessage,
                    GroupRideStatusAction.completed =>
                      l10n.rideCompletedMessage,
                    GroupRideStatusAction.cancelled =>
                      l10n.rideCancelledMessage,
                    GroupRideStatusAction.postponed =>
                      l10n.ridePostponedMessage,
                  };
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(message),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: const Color(0xFF1F3D2B),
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
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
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
                                    return ValueListenableBuilder<bool>(
                                      valueListenable: _isRefreshDisabled,
                                      builder: (context, isRefreshDisabled, _) {
                                        return GroupParticipantsSection(
                                          data: widget.data,
                                          sessionDetails: voiceState.session,
                                          isLoadingSession: _isLoadingSession,
                                          currentUserId: currentUserId,
                                          showSettingsButton: showSettingsButton,
                                          activeSpeakers:
                                              voiceState.activeSpeakers.toSet(),
                                          participantQualities:
                                              voiceState.participantQualities,
                                          isCurrentUserMicOn: voiceState.isMicOn,
                                          isInVoice: voiceState.isInVoiceChannel,
                                          onToggleMic: _handleToggleMic,
                                          onRefresh: isRefreshDisabled
                                              ? null
                                              : _handleRefresh,
                                          onInvite: _handleInvite,
                                          onSettings: _handleOpenSettings,
                                          onKickUser: _kickUser,
                                          onMuteUser: _muteUser,
                                          onTransferHost: _transferHost,
                                          onPromote: _promoteUser,
                                          onDemote: _demoteUser,
                                          friendIds: _friendIds,
                                          pendingFriendIds: _pendingFriendIds,
                                          sendingFriendIds: _sendingFriendIds,
                                          onAddFriend: _handleSendFriendRequest,
                                          joinRequestsButton: _isRideOrganizer(
                                            currentUserId,
                                          )
                                              ? JoinRequestsBadge(
                                                  key: ValueKey(
                                                    'join-requests-$_effectiveRideId',
                                                  ),
                                                  rideId: _effectiveRideId,
                                                  size: 36,
                                                )
                                              : null,
                                        );
                                      },
                                    );
                                  },
                                ),
                                if (_effectiveRideId > 0)
                                  ValueListenableBuilder<bool>(
                                    valueListenable: _isSavingRoute,
                                    builder: (context, isSavingRoute, _) {
                                      return GroupRouteSection(
                                        rideDetails: _rideDetails,
                                        onPreview: _openRoutePreview,
                                        onNavigate: _startRouteNavigation,
                                        // Rota ekleme yalnızca organizatörde;
                                        // rotasız oluşturulan turun rotayı
                                        // ekleyebileceği tek yer burası.
                                        onCreateRoute:
                                            _isRideOrganizer(currentUserId)
                                                ? _createRouteForRide
                                                : null,
                                        isSavingRoute: isSavingRoute,
                                      );
                                    },
                                  ),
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
                  // [ODA MODEL] Kompakt yan yana Sohbet + Ses kontrol barı.
                  BlocBuilder<VoiceSessionBloc, VoiceSessionState>(
                    buildWhen: (previous, current) =>
                        previous.isInVoiceChannel != current.isInVoiceChannel ||
                        previous.isMicOn != current.isMicOn ||
                        previous.rtcStatus != current.rtcStatus ||
                        previous.activeSpeakers != current.activeSpeakers,
                    builder: (context, voiceState) {
                      final rideId = _effectiveRideId;
                      return VoiceControlBar(
                        isInVoiceChannel: voiceState.isInVoiceChannel,
                        isMicOn: voiceState.isMicOn,
                        rtcStatus: voiceState.rtcStatus,
                        activeSpeakerCount: voiceState.activeSpeakers.length,
                        onJoinVoice: _handleJoinVoice,
                        onLeaveVoice: _handleLeaveVoice,
                        onToggleMic: _handleToggleMic,
                        onOpenChat: rideId > 0
                            ? () => context.push(
                                '/communication/group-chat',
                                extra: {
                                  'rideId': rideId,
                                  'title': widget.data.groupName,
                                },
                              )
                            : null,
                        chatLabel: l10n.groupChatOpen,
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
    _isSavingRoute.dispose();
    _isRefreshDisabled.dispose();
    super.dispose();
  }
}
