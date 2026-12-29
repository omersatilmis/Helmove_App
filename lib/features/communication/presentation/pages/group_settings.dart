import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/app_input_field.dart';
import '../../../../core/widgets/app_frosted_button.dart';
import '../../../../core/utils/friendship_error_mapper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../voice_session/presentation/bloc/voice_session_bloc.dart';
import '../../../voice_session/presentation/bloc/voice_session_event.dart';
import 'package:helmove/features/group_ride/presentation/bloc/group_ride_bloc.dart';
import 'package:helmove/features/group_ride/presentation/bloc/group_ride_event.dart';
import 'package:helmove/features/group_ride/presentation/bloc/group_ride_state.dart';
import 'package:helmove/features/group_ride/presentation/models/group_ride_args.dart';
import '../../../../features/auth/domain/repositories/auth_repository.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../features/group_ride/data/dto/create_group_ride_request_dto.dart';
import '../../../../features/group_ride/domain/entities/group_ride_entity.dart';
import '../../../../core/navigation/base_navigation_args.dart';
import '../../../../core/mixins/navigation_guard_mixin.dart';
import '../../../../features/attendance_management/domain/entities/group_role.dart';
import 'package:helmove/core/error/failure_l10n.dart';

class GroupSettings extends StatefulWidget {
  final GroupRideArgs data;
  final ScrollController? scrollController;

  const GroupSettings({super.key, required this.data, this.scrollController});

  @override
  State<GroupSettings> createState() => _GroupSettingsState();
}

class _GroupSettingsState extends State<GroupSettings>
    with NavigationGuardMixin<GroupSettings> {
  @override
  BaseNavigationArgs? get args => widget.data;

  // Kontrolcüler
  late TextEditingController _groupNameController;
  late TextEditingController _destinationController;
  late TextEditingController _descriptionController;

  // Durum değişkenleri
  late String selectedPrivacy;
  late String selectedDifficulty;
  late String selectedRidingStyle;
  late String selectedMaxParticipantsKey;

  // Permissions
  bool canEdit = false;
  bool canDelete = false;

  // Katılımcı Seçenekleri (Map)
  final List<int> participantCounts = [4, 6, 8, 10, 12];
  late int selectedMaxParticipants;

  @override
  void initState() {
    super.initState();
    // 1. Verileri Doldur (Pre-fill)
    _groupNameController = TextEditingController(text: widget.data.groupName);
    _destinationController = TextEditingController(
      text: widget.data.destination,
    );
    _descriptionController = TextEditingController(
      text: widget.data.description,
    );

    selectedPrivacy = widget.data.privacy ?? "Public";
    selectedDifficulty = widget.data.difficulty ?? "Beginner";
    selectedRidingStyle = widget.data.ridingStyle ?? "Sakin";
    selectedMaxParticipants = widget.data.maxParticipants ?? 6;

    // 2. Yetki Kontrolü (ReadOnly Mode)
    _checkPermission();

    // 3. Güncel Verileri Yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroupRideBloc>().add(
        LoadGroupRideDetailsEvent(widget.data.rideId),
      );
    });
  }

  Future<void> _checkPermission() async {
    final user = await sl<AuthRepository>().getPersistedUser();
    if (user == null || !mounted) return;

    // 1. Admin = Organizer of the GroupRide
    final bool isAdmin =
        (widget.data.organizerId != null && user.id == widget.data.organizerId);

    // 2. Admin = adminId of the VoiceSession
    bool isHost = false;
    try {
      final vsState = context.read<VoiceSessionBloc>().state;
      if (vsState.session != null) {
        isHost =
            vsState.session!.adminId == user.id ||
            vsState.session!.participants.any(
              (p) =>
                  p.userId == user.id &&
                  (p.role == GroupRole.admin || p.role == GroupRole.captain),
            );
      }
    } catch (_) {
      // VoiceSessionBloc not available in tree — skip
    }

    setState(() {
      canEdit = isAdmin || isHost;
      canDelete = isAdmin || isHost;
    });
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _destinationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _updateControllers(GroupRideEntity ride) {
    if (_groupNameController.text != ride.title) {
      _groupNameController.text = ride.title;
    }
    if (_destinationController.text != ride.endLocation) {
      _destinationController.text = ride.endLocation;
    }
    if (_descriptionController.text != ride.description) {
      _descriptionController.text = ride.description ?? "";
    }

    setState(() {
      selectedDifficulty = ride.difficulty ?? "Beginner";
      selectedRidingStyle = ride.ridingStyle ?? "Sakin";
      selectedMaxParticipants = ride.maxParticipants;
    });
  }

  // Güncelleme İşlemi
  void _onUpdate() {
    if (!canEdit) return;

    FocusManager.instance.primaryFocus?.unfocus();

    final request = CreateGroupRideRequestDto(
      title: _groupNameController.text.trim(),
      description: _descriptionController.text.trim(),
      startDateTime: widget.data.startDateTime ?? DateTime.now(),
      endDateTime:
          widget.data.endDateTime ??
          DateTime.now().add(const Duration(hours: 2)),
      startLocation: widget.data.startLocation ?? "",
      startLatitude: widget.data.startLatitude ?? 0,
      startLongitude: widget.data.startLongitude ?? 0,
      endLocation: _destinationController.text.trim(),
      endLatitude: widget.data.endLatitude ?? 0,
      endLongitude: widget.data.endLongitude ?? 0,
      maxParticipants: selectedMaxParticipants,
      difficulty: selectedDifficulty,
      ridingStyle: selectedRidingStyle,
      privacy: selectedPrivacy,
    );

    context.read<GroupRideBloc>().add(
      UpdateGroupRideEvent(
        widget.data.rideId,
        request,
        widget.data.organizerId ?? 0,
      ),
    );
  }

  void _onDelete() {
    // ── STEP 1: Dispatch to BOTH Blocs ──
    context.read<GroupRideBloc>().add(
      DeleteGroupRideEvent(
        widget.data.rideId,
        sessionId: widget.data.sessionId,
      ),
    );
    if (widget.data.sessionId != null) {
      context.read<VoiceSessionBloc>().add(
        EndVoiceSessionEvent(widget.data.sessionId!),
      );
    }

    // ── STEP 2: Optimistic UI cleanup ──
    context.read<GroupRideBloc>().add(const ClearGroupDataEvent());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final labelStyle = AppTextStyles.bodySmall.copyWith(
      color: secondaryText,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      fontSize: 11.5,
    );

    return BlocListener<GroupRideBloc, GroupRideState>(
      listener: (context, state) {
        if (state is GroupRideDeleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.groupRideAndVoiceSessionEnded),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: const Color(0xFF1F3D2B),
            ),
          );
          context.go('/communication');
        } else if (state is GroupRideFailure) {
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
        } else if (state is GroupRideSuccess) {
          _updateControllers(state.ride);
          if (state.message.contains(l10n.updated)) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(resolveErrorText(state.message, l10n)),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                backgroundColor: const Color(0xFF1F3D2B),
              ),
            );
          }
        }
      },
      child: BlocBuilder<GroupRideBloc, GroupRideState>(
        builder: (context, state) {
          final isLoading = state is GroupRideLoading;

          return Scaffold(
            backgroundColor: bgColor,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppFrostedButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => context.pop(),
                        ),
                        Text(
                          l10n.groupSettings,
                          style: AppTextStyles.h3.copyWith(
                            color: primaryText,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 44),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      controller: widget.scrollController,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              const SizedBox(height: 12),

                              Padding(
                                padding: const EdgeInsets.only(left: 6, bottom: 8),
                                child: Text(l10n.groupName.toUpperCase(), style: labelStyle),
                              ),
                              AppInputField(
                                controller: _groupNameController,
                                hint: l10n.groupNameHint,
                                leadingIcon: Icons.group_rounded,
                                enabled: canEdit,
                              ),
                              const SizedBox(height: 18),

                              Padding(
                                padding: const EdgeInsets.only(left: 6, bottom: 8),
                                child: Text(l10n.maxRiders.toUpperCase(), style: labelStyle),
                              ),
                              _buildGlassDropdown(isDark, l10n),
                              const SizedBox(height: 18),

                              Padding(
                                padding: const EdgeInsets.only(left: 6, bottom: 8),
                                child: Text(l10n.groupPrivacy.toUpperCase(), style: labelStyle),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildPrivacyCard(
                                      title: l10n.public,
                                      subtitle: l10n.everyoneCanJoin,
                                      icon: Icons.public_rounded,
                                      isSelected: selectedPrivacy == 'Public',
                                      isDark: isDark,
                                      onTap: canEdit
                                          ? () {
                                              HapticFeedback.selectionClick();
                                              setState(() => selectedPrivacy = 'Public');
                                            }
                                          : () {},
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildPrivacyCard(
                                      title: l10n.private,
                                      subtitle: l10n.onlyInvitees,
                                      icon: Icons.lock_rounded,
                                      isSelected: selectedPrivacy == 'Private',
                                      isDark: isDark,
                                      onTap: canEdit
                                          ? () {
                                              HapticFeedback.selectionClick();
                                              setState(() => selectedPrivacy = 'Private');
                                            }
                                          : () {},
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              Padding(
                                padding: const EdgeInsets.only(left: 6, bottom: 8),
                                child: Text(l10n.destination.toUpperCase(), style: labelStyle),
                              ),
                              AppInputField(
                                controller: _destinationController,
                                hint: l10n.destinationHint,
                                leadingIcon: Icons.map_rounded,
                                enabled: canEdit,
                              ),
                              const SizedBox(height: 18),

                              Padding(
                                padding: const EdgeInsets.only(left: 6, bottom: 8),
                                child: Text(l10n.ridingStyle.toUpperCase(), style: labelStyle),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildAccordionSelector(
                                      title: selectedRidingStyle,
                                      icon: Icons.two_wheeler_rounded,
                                      options: ['Sakin', 'Tour', 'Viraj', 'Sehir'],
                                      isDark: isDark,
                                      onSelected: canEdit
                                          ? (val) {
                                              HapticFeedback.selectionClick();
                                              setState(() => selectedRidingStyle = val);
                                            }
                                          : (val) {},
                                      l10n: l10n,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildAccordionSelector(
                                      title: selectedDifficulty,
                                      icon: Icons.speed_rounded,
                                      options: [
                                        'Beginner',
                                        'Intermediate',
                                        'Advanced',
                                        'Expert',
                                      ],
                                      isDark: isDark,
                                      onSelected: canEdit
                                          ? (val) {
                                              HapticFeedback.selectionClick();
                                              setState(() => selectedDifficulty = val);
                                            }
                                          : (val) {},
                                      l10n: l10n,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              Padding(
                                padding: const EdgeInsets.only(left: 6, bottom: 8),
                                child: Text(l10n.description.toUpperCase(), style: labelStyle),
                              ),
                              AppInputField(
                                controller: _descriptionController,
                                hint: l10n.descriptionHint,
                                leadingIcon: Icons.description_rounded,
                                maxLines: 3,
                                enabled: canEdit,
                              ),
                              const SizedBox(height: 28),
                            ]),
                          ),
                        ),

                        if (canEdit || canDelete)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      if (canDelete)
                                        Expanded(
                                          child: SizedBox(
                                            height: 52,
                                            child: TextButton(
                                              onPressed: isLoading ? null : _onDelete,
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
                                              child: isLoading
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child: CircularProgressIndicator.adaptive(
                                                        strokeWidth: 2,
                                                      ),
                                                    )
                                                  : Text(
                                                      l10n.terminate,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      if (canDelete && canEdit)
                                        const SizedBox(width: 12),
                                      if (canEdit)
                                        Expanded(
                                          child: SizedBox(
                                            height: 52,
                                            child: TextButton(
                                              onPressed: isLoading ? null : _onUpdate,
                                              style: TextButton.styleFrom(
                                                backgroundColor: isDark
                                                    ? AppColors.darkPrimarySoftFill
                                                    : AppColors.lightPrimarySoftFill,
                                                foregroundColor: isDark
                                                    ? AppColors.darkPrimarySoftText
                                                    : AppColors.lightPrimarySoftText,
                                                shape: StadiumBorder(
                                                  side: BorderSide(
                                                    color: isDark
                                                        ? AppColors.darkPrimarySoftBorder
                                                        : AppColors.lightPrimarySoftBorder,
                                                    width: 1,
                                                  ),
                                                ),
                                              ),
                                              child: isLoading
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child: CircularProgressIndicator.adaptive(
                                                        strokeWidth: 2,
                                                      ),
                                                    )
                                                  : Text(
                                                      l10n.update,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: MediaQuery.of(context).padding.bottom + 80,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        if (!canEdit && !canDelete)
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: MediaQuery.of(context).padding.bottom + 80,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGlassDropdown(bool isDark, AppLocalizations l10n) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: hairline, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedMaxParticipants,
          dropdownColor: cardBg,
          borderRadius: BorderRadius.circular(20),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: secondaryText,
          ),
          isExpanded: true,
          style: AppTextStyles.bodyLarge.copyWith(
            color: primaryText,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          items: participantCounts.map((int val) {
            return DropdownMenuItem<int>(
              value: val,
              child: Text(l10n.ridersCount(val)),
            );
          }).toList(),
          onChanged: canEdit
              ? (newValue) {
                  if (newValue != null) {
                    HapticFeedback.selectionClick();
                    setState(() => selectedMaxParticipants = newValue);
                  }
                }
              : null,
        ),
      ),
    );
  }

  Widget _buildPrivacyCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final bg = isSelected
        ? (isDark
              ? AppColors.darkPrimarySoftFill
              : AppColors.lightPrimarySoftFill)
        : (isDark ? AppColors.darkSurface : Colors.white);
    final border = isSelected
        ? (isDark
              ? AppColors.darkPrimarySoftBorder
              : AppColors.lightPrimarySoftBorder)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.06));
    final fg = isSelected
        ? (isDark
              ? AppColors.darkPrimarySoftText
              : AppColors.lightPrimarySoftText)
        : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);
    final sub = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: fg, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: AppTextStyles.bodySmall.copyWith(
                color: sub,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccordionSelector({
    required String title,
    required IconData icon,
    required List<String> options,
    required bool isDark,
    required Function(String) onSelected,
    required AppLocalizations l10n,
  }) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accentText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return PopupMenuButton<String>(
      enabled: canEdit,
      onSelected: onSelected,
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: hairline, width: 1),
      ),
      offset: const Offset(0, -4),
      itemBuilder: (context) => options.map((opt) {
        final selected = opt == title;
        return PopupMenuItem<String>(
          value: opt,
          child: Text(
            _getLocalizedOption(opt, l10n),
            style: AppTextStyles.bodySmall.copyWith(
              color: selected ? accentText : primaryText,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13.5,
            ),
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: hairline, width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: accentText, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _getLocalizedOption(title, l10n),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: primaryText,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: secondaryText,
              size: 19,
            ),
          ],
        ),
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
      default:
        return option;
    }
  }
}
