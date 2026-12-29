import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:go_router/go_router.dart';

// --- DI & CORE WIDGETS ---
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/app_input_field.dart';
import '../../../../core/widgets/app_frosted_button.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../content/posts/presentation/widgets/share_ride_to_feed_sheet.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/utils/friendship_error_mapper.dart';
import 'package:helmove/l10n/app_localizations.dart';

// --- DOMAIN & ENTITIES ---
import '../../../friendship/domain/entities/friend_user_entity.dart';
import '../../../voice_session/data/dto/invite_users_request_dto.dart';

// --- BLOCS ---
import '../../../friendship/presentation/bloc/list/friendship_list_bloc.dart';
import '../../../friendship/presentation/bloc/list/friendship_list_event.dart';
import '../../../friendship/presentation/bloc/list/friendship_list_state.dart';
import '../../../discover/presentation/bloc/discover_bloc.dart';
import '../../../discover/presentation/bloc/discover_event.dart';
import '../../../discover/presentation/bloc/discover_state.dart';
import '../../../voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../../voice_session/presentation/bloc/voice_session_event.dart';
import '../../../voice_session/presentation/bloc/voice_session_state.dart';
import '../../../voice_session/domain/entities/voice_session_entity.dart';
import '../../../group_ride/presentation/bloc/group_ride_bloc.dart';
import '../../../group_ride/presentation/bloc/group_ride_event.dart';
import '../../../group_ride/presentation/bloc/group_ride_state.dart';
import '../../../group_ride/data/dto/create_group_ride_request_dto.dart';
import '../../../group_ride/presentation/models/group_ride_args.dart';

// --- LOCAL WIDGETS ---
import '../widgets/invite_rider_card.dart';

import '../../../../core/navigation/base_navigation_args.dart';
import '../../../../core/mixins/navigation_guard_mixin.dart';
import '../models/invite_args.dart';
import 'package:helmove/core/error/failure_l10n.dart';

class InvitePage extends StatefulWidget {
  final InviteArgs args;

  const InvitePage({super.key, required this.args});

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage>
    with NavigationGuardMixin<InvitePage> {
  @override
  BaseNavigationArgs? get args => widget.args;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<FriendshipListBloc>()..add(LoadMyFriendsEvent()),
        ),
        BlocProvider(create: (_) => sl<DiscoverBloc>()),
        BlocProvider.value(value: sl<VoiceSessionBloc>()),
        BlocProvider.value(value: context.read<GroupRideBloc>()),
      ],
      child: _InviteView(args: widget.args),
    );
  }
}

class _InviteView extends StatefulWidget {
  final InviteArgs args;

  const _InviteView({required this.args});

  @override
  State<_InviteView> createState() => _InviteViewState();
}

class _InviteViewState extends State<_InviteView> {
  final List<FriendUserEntity> _selectedRiders = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    if (widget.args.sessionId > 0) {
      context.read<VoiceSessionBloc>().add(
        GetVoiceSessionDetailsEvent(widget.args.sessionId),
      );
    }
  }

  void _toggleRider(FriendUserEntity rider) {
    HapticFeedback.lightImpact();
    setState(() {
      final index = _selectedRiders.indexWhere((r) => r.userId == rider.userId);
      if (index != -1) {
        _selectedRiders.removeAt(index);
      } else {
        _selectedRiders.add(rider);
        // Arama sonucundan eklediyse aramayı temizle ve klavyeyi kapat
        if (_isSearching) {
          _isSearching = false;
          _searchController.clear();
          FocusManager.instance.primaryFocus?.unfocus();
        }
      }
    });
  }

  void _performSearch() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      setState(() => _isSearching = true);
      context.read<DiscoverBloc>().add(SearchUsersEvent(query: query));
    } else {
      setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final session = context.select<VoiceSessionBloc, VoiceSessionEntity?>(
      (bloc) => bloc.state.session,
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<VoiceSessionBloc, VoiceSessionState>(
          listener: (context, state) {
            if (state.status == VoiceSessionStatus.created) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.voiceSessionCreated),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              );
            } else if (state.status == VoiceSessionStatus.inviteSent) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.invitesSentSuccess),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: const Color(0xFF1F3D2B),
                ),
              );
              context.pop();
            } else if (state.status == VoiceSessionStatus.error) {
              final mappedMessage = FriendshipErrorMapper.mapForUi(
                rawMessage: errorTextOr(state.message, l10n.unknownError),
                l10n: l10n,
                fallback: l10n.unknownError,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(mappedMessage),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: const Color(0xFF472020),
                ),
              );
            }
          },
        ),
        BlocListener<GroupRideBloc, GroupRideState>(
          listener: (context, state) {
            if (state is GroupRideFailure) {
              final mappedMessage = FriendshipErrorMapper.mapForUi(
                rawMessage: state.message,
                l10n: l10n,
                fallback: l10n.errorOccurred,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.errorWithPrefix(mappedMessage)),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: const Color(0xFF472020),
                ),
              );
            } else if (state is GroupRideCreatedSync) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.groupAndVoiceCreated),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: const Color(0xFF1F3D2B),
                ),
              );
              // Navigate to Group Page with the new data
              // 使用 context.go to reset the stack so Back button goes to Communication Page
              context.go(
                '/communication/group-page',
                extra: GroupRideArgs(
                  rideId: state.ride.id,
                  sessionId: state.sessionId,
                  groupName: state.ride.title,
                  maxParticipants: state.ride.maxParticipants,
                  currentParticipants: 1,
                  destination: state.ride.endLocation,
                  ridingStyle: state.ride.ridingStyle,
                  privacy: "Public",
                ),
              );
            } else if (state is GroupRideSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(resolveErrorText(state.message, AppLocalizations.of(context)!)),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: const Color(0xFF452E1A),
                ),
              );
              context.go(
                '/communication/group-page',
                extra: GroupRideArgs(
                  rideId: state.ride.id,
                  groupName: state.ride.title,
                  maxParticipants: state.ride.maxParticipants,
                  currentParticipants: 1,
                  destination: state.ride.endLocation,
                  ridingStyle: state.ride.difficulty ?? l10n.chill,
                  privacy: "Public",
                ),
              );
            }
          },
        ),
      ],
      child: AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // 🔥 Stack yerine Column yapısı (Sabit Header ve Footer için)
          body: SafeArea(
            child: Column(
              children: [
                // --- 1. HEADER (SABİT) ---
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 16.0,
                  ),
                  child: Row(
                    children: [
                      AppFrostedButton(
                        icon: Icons.close,
                        size: 44,
                        onTap: () => context.pop(),
                      ),
                      Expanded(
                        child: Text(
                          l10n.inviteRiders,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h3.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      // Sağ taraf boş kalsın ki başlık ortalansın (veya buraya başka buton eklenebilir)
                      const SizedBox(width: 44),
                    ],
                  ),
                ),

                // --- 2. İÇERİK (SCROLLABLE & EXPANDED) ---
                Expanded(
                  child: Column(
                    children: [
                      // SEÇİLENLER (Yatay Liste)
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) =>
                            SizeTransition(sizeFactor: anim, child: child),
                        child: _selectedRiders.isEmpty
                            ? const SizedBox.shrink()
                            : Padding(
                                key: const ValueKey("selected"),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  10,
                                ),
                                child: SizedBox(
                                  height: 90,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    clipBehavior: Clip.none,
                                    itemCount: _selectedRiders.length,
                                    itemBuilder: (context, index) {
                                      return _buildSelectedAvatar(
                                        _selectedRiders[index],
                                        colorScheme,
                                      );
                                    },
                                  ),
                                ),
                              ),
                      ),

                      // ARAMA INPUTU
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: AppInputField(
                          controller: _searchController,
                          hint: l10n.searchUsers,
                          leadingIcon: Icons.search,
                          textInputAction: TextInputAction.search,
                          onFieldSubmitted: (_) => _performSearch(),
                          onChanged: (val) {
                            if (val.isEmpty && _isSearching) {
                              setState(() => _isSearching = false);
                            }
                          },
                          suffixWidget: IconButton(
                            icon: Icon(
                              Icons.arrow_forward,
                              color: colorScheme.primary,
                            ),
                            onPressed: _performSearch,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // KULLANICI LİSTESİ (Expanded ile kalan alanı kaplar)
                      Expanded(
                        child: _isSearching
                            ? _buildSearchResults(session)
                            : _buildFriendsList(session),
                      ),
                    ],
                  ),
                ),

                // --- 3. FOOTER (SABİT BUTON) ---
                // Feed paylaşımı yalnızca tur zaten oluşmuşsa mümkün —
                // create akışında (isFromCreateGroup) henüz rideId yok.
                if (!widget.args.isFromCreateGroup &&
                    (widget.args.rideId ?? 0) > 0)
                  _buildShareOnFeedBlock(context, l10n, colorScheme),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: BlocBuilder<GroupRideBloc, GroupRideState>(
                    builder: (context, rideState) {
                      return BlocBuilder<VoiceSessionBloc, VoiceSessionState>(
                        builder: (context, vsState) {
                          final isLoading =
                              rideState is GroupRideLoading ||
                              vsState.status == VoiceSessionStatus.loading;
                          return AppFrostedTextButton(
                            text: widget.args.isFromCreateGroup
                                ? l10n.createGroup
                                : l10n.inviteUsers,
                            isLoading: isLoading,
                            height: 52,
                            // 🔥 Turuncu (Primary) Renk
                            backgroundColor: colorScheme.primary.withValues(
                              alpha: 0.1,
                            ),
                            textColor: colorScheme.primary,
                            onPressed: isLoading
                                ? null
                                : () {
                                    if (widget.args.isFromCreateGroup &&
                                        widget.args.groupData != null) {
                                      // ... (Log omitted for brevity)
                                      // ... (CreateGroupRideRequestDto building omitted)
                                      // [Veri kalitesi] Gerçek başlangıç tarihi
                                      // + koordinatı create formundan gelir
                                      // (yoksa eski fallback: now / 0,0).
                                      final gd = widget.args.groupData!;
                                      final startDt =
                                          DateTime.tryParse(
                                            gd['startDateTime']?.toString() ??
                                                '',
                                          ) ??
                                          DateTime.now();
                                      final startLat =
                                          (gd['startLatitude'] as num?)
                                              ?.toDouble() ??
                                          0.0;
                                      final startLng =
                                          (gd['startLongitude'] as num?)
                                              ?.toDouble() ??
                                          0.0;
                                      final startLoc =
                                          (gd['startLocation']?.toString() ?? '')
                                              .isNotEmpty
                                          ? gd['startLocation'].toString()
                                          : l10n.currentLocation;
                                      final request = CreateGroupRideRequestDto(
                                        title:
                                            widget
                                                .args
                                                .groupData!["groupName"] ??
                                            l10n.newGroup,
                                        description:
                                            (widget
                                                    .args
                                                    .groupData!["description"]
                                                    ?.toString()
                                                    .isNotEmpty ??
                                                false)
                                            ? widget
                                                  .args
                                                  .groupData!["description"]
                                            : l10n.notSpecified,
                                        maxParticipants:
                                            widget
                                                .args
                                                .groupData!["maxParticipants"] ??
                                            10,
                                        privacy:
                                            widget.args.groupData!["privacy"] ??
                                            "Public",
                                        startDateTime: startDt,
                                        endDateTime: startDt.add(
                                          const Duration(hours: 4),
                                        ),
                                        startLocation: startLoc,
                                        startLatitude: startLat,
                                        startLongitude: startLng,
                                        endLocation:
                                            (gd['endLocation']?.toString() ?? '')
                                                .isNotEmpty
                                            ? gd['endLocation'].toString()
                                            : (gd['destination']?.toString() ??
                                                  l10n.destinationNotSpecified),
                                        endLatitude:
                                            (gd['endLatitude'] as num?)
                                                ?.toDouble() ??
                                            0.0,
                                        endLongitude:
                                            (gd['endLongitude'] as num?)
                                                ?.toDouble() ??
                                            0.0,
                                        difficulty:
                                            widget
                                                .args
                                                .groupData!["difficulty"] ??
                                            "Beginner",
                                        ridingStyle:
                                            widget
                                                .args
                                                .groupData!["ridingStyle"] ??
                                            l10n.chill,
                                        invitedUserIds: _selectedRiders
                                            .map((e) => e.userId)
                                            .toList(),
                                        // Ortak rota (planlayıcıdan)
                                        routeGeometry: gd['routeGeometry']
                                            ?.toString(),
                                        routeProfile: gd['routeProfile']
                                            ?.toString(),
                                        routeDistanceMeters:
                                            (gd['routeDistanceMeters'] as num?)
                                                ?.toDouble(),
                                        routeDurationSeconds:
                                            (gd['routeDurationSeconds'] as num?)
                                                ?.toInt(),
                                      );

                                      context.read<GroupRideBloc>().add(
                                        CreateGroupRideEvent(request),
                                      );
                                    } else if (widget.args.sessionId > 0 &&
                                        _selectedRiders.isNotEmpty) {
                                      debugPrint(
                                        "📨 [VoiceSession] Davet event'i gönderiliyor. SessionID: ${widget.args.sessionId}",
                                      );
                                      final request = InviteUsersRequestDto(
                                        userIds: _selectedRiders
                                            .map((e) => e.userId)
                                            .toList(),
                                      );
                                      context.read<VoiceSessionBloc>().add(
                                        InviteUsersEvent(
                                          widget.args.sessionId,
                                          request,
                                        ),
                                      );
                                      // Button will be disabled due to loading state, no need to pop here.
                                    } else {
                                      debugPrint(
                                        "🔙 [GroupRide] Geri dönülüyor: ${_selectedRiders.length} kişi",
                                      );
                                      context.pop(_selectedRiders);
                                    }
                                  },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  /// Davet butonunun üstündeki "Feed'de Paylaş" aksiyonu + açıklaması.
  /// Davet listesi arkadaşlarla sınırlıyken feed paylaşımı turu herkese açar.
  Widget _buildShareOnFeedBlock(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFrostedTextButton(
            text: l10n.shareRideOnFeed,
            height: 48,
            onPressed: _shareRideOnFeed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.ios_share_rounded, size: 18),
                const SizedBox(width: 8),
                Text(l10n.shareRideOnFeed),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.shareRideOnFeedHint,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 11.5,
              height: 1.3,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareRideOnFeed() async {
    final rideId = widget.args.rideId;
    if (rideId == null || rideId <= 0) return;

    final l10n = AppLocalizations.of(context)!;
    final shared = await ShareRideToFeedSheet.show(
      context,
      rideId: rideId,
      rideTitle: widget.args.rideTitle ?? l10n.newGroup,
    );
    if (shared == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.shareRideOnFeedSuccess)),
      );
    }
  }

  Widget _buildSelectedAvatar(FriendUserEntity rider, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.only(right: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundImage:
                      (rider.profilePictureUrl != null &&
                          rider.profilePictureUrl!.isNotEmpty)
                      ? CachedNetworkImageProvider(rider.profilePictureUrl!.toAbsoluteImageUrl())
                      : null,
                  child:
                      (rider.profilePictureUrl == null ||
                          rider.profilePictureUrl!.isEmpty)
                      ? Text(rider.username[0].toUpperCase())
                      : null,
                ),
              ),
              Positioned(
                right: -2,
                top: -2,
                child: GestureDetector(
                  onTap: () => _toggleRider(rider),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colorScheme.error,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colorScheme.surface,
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 10,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 60,
            child: Text(
              rider.username,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(VoiceSessionEntity? session) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<DiscoverBloc, DiscoverState>(
      builder: (context, state) {
        if (state is DiscoverLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is DiscoverFailure) {
          final mappedMessage = FriendshipErrorMapper.mapForUi(
            rawMessage: state.message,
            l10n: l10n,
            fallback: l10n.errorOccurred,
          );
          return Center(child: Text(mappedMessage));
        } else if (state is DiscoverLoaded) {
          final results = state.results;
          if (results.isEmpty) {
            return Center(child: Text(l10n.noResultsFound));
          }
          return _buildRiderList(
            results,
            isFriendshipFixed: false,
            session: session,
          );
        }
        return Center(child: Text(l10n.pressSearchToStart));
      },
    );
  }

  Widget _buildFriendsList(VoiceSessionEntity? session) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<FriendshipListBloc, FriendshipListState>(
      builder: (context, state) {
        if (state is FriendshipListLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is FriendshipListFailure) {
          final mappedMessage = FriendshipErrorMapper.mapForUi(
            rawMessage: state.message,
            l10n: l10n,
            fallback: l10n.errorOccurred,
          );
          return Center(child: Text(mappedMessage));
        } else if (state is MyFriendsLoaded) {
          final friends = state.friends;
          if (friends.isEmpty) {
            return Center(child: Text(l10n.noFriendsYet));
          }
          return _buildRiderList(
            friends,
            isFriendshipFixed: true,
            session: session,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildRiderList(
    List<FriendUserEntity> riders, {
    required bool isFriendshipFixed,
    required VoiceSessionEntity? session,
  }) {
    final statusByUserId = <int, String>{
      for (final p in session?.participants ?? const []) p.userId: p.status,
    };

    // Liste scroll edilebilir, footer sabit olduğu için bottom padding'e gerek yok (Container padding'i var)
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      physics: const BouncingScrollPhysics(),
      itemCount: riders.length,
      itemBuilder: (context, index) {
        final rider = riders[index];
        final isSelected = _selectedRiders.any((r) => r.userId == rider.userId);
        final inviteStatus = _mapInviteStatus(statusByUserId[rider.userId]);

        return InviteRiderCard(
          firstName: rider.firstName ?? "",
          lastName: rider.lastName ?? "",
          username: rider.username,
          profileImageUrl: rider.profilePictureUrl ?? "",
          isFriend: isFriendshipFixed,
          isSelected: isSelected,
          inviteStatus: inviteStatus,
          onInviteTap: () => _toggleRider(rider),
          onFriendshipTap: () {},
        );
      },
    );
  }

  InviteStatus _mapInviteStatus(String? status) {
    switch (status) {
      case 'Invited':
        return InviteStatus.pending;
      case 'Accepted':
      case 'Joined':
      case 'Disconnected':
        return InviteStatus.accepted;
      case 'Rejected':
      case 'Left':
        return InviteStatus.rejected;
      default:
        return InviteStatus.none;
    }
  }
}
