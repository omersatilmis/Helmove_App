import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

// --- PROJE İMPORTLARI ---
import '../../../map/domain/entities/location_entity.dart';
import '../../../map/presentation/models/route_planner_args.dart';
import '../../../map/presentation/models/route_plan_result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
// Merkezi Input
import '../../../../core/widgets/app_input_field.dart';
// Merkezi Butonlar
import '../../../../core/widgets/app_frosted_button.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
// import '../../domain/entities/group_ride_data.dart';

class CreateGroupRide extends StatefulWidget {
  const CreateGroupRide({super.key});

  @override
  State<CreateGroupRide> createState() => _CreateGroupRideState();
}

class _CreateGroupRideState extends State<CreateGroupRide> {
  // Kontrolcüler
  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  // Durum değişkenleri
  String selectedPrivacy = 'Public';
  String selectedDifficulty = 'Beginner';
  // Canonical backend değerleri: 'Sakin' | 'Tour' | 'Viraj' | 'Sehir'
  // (group_settings.dart ile aynı sözleşme)
  String selectedRidingStyle = 'Sakin';

  // Başlangıç tarihi & saati (varsayılan: 1 saat sonrası, kullanıcı değiştirir).
  DateTime _selectedStart = DateTime.now().add(const Duration(hours: 1));

  // Organizatörün haritada planladığı rota (başlangıç + hedef + duraklar +
  // seçilen alternatif). Zorunlu; null iken "Devam" engellenir.
  RoutePlanResult? _routePlan;

  // GPS konumu alınırken butonu kilitle (çift dokunmayı önle).
  bool _proceeding = false;

  // Katılımcı Seçenekleri (Map)
  Map<String, int> get participantOptions {
    final curL10n = l10n;
    if (curL10n == null) return {};
    return {
      curL10n.ridersCount(4): 4,
      curL10n.ridersCount(6): 6,
      curL10n.ridersCount(8): 8,
      curL10n.ridersCount(10): 10,
      curL10n.ridersCount(12): 12,
    };
  }

  late String selectedMaxParticipantsKey;
  bool _initializedParticipants = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedParticipants && participantOptions.isNotEmpty) {
      // Varsayılan olarak 6 riders seçili gelsin (sonraki rebuild'lerde seçimi sıfırlama).
      selectedMaxParticipantsKey = participantOptions.keys.firstWhere(
        (k) => k.contains('6'),
        orElse: () => participantOptions.keys.first,
      );
      _initializedParticipants = true;
    }
  }

  AppLocalizations? get l10n => AppLocalizations.of(context);

  @override
  void dispose() {
    _groupNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // İşleme Devam Et
  Future<void> _onProceed() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (l10n == null || _proceeding) return;

    setState(() => _proceeding = true);

    final plan = _routePlan;
    final groupName = _groupNameController.text.trim();
    final finalGroupName = groupName.isNotEmpty ? groupName : l10n!.defaultGroupName;
    final maxParticipants = participantOptions[selectedMaxParticipantsKey] ?? 6;
    final descriptionText = _descriptionController.text.trim();
    final curL10n = l10n!;

    // InviteArgs.fromExtra() Map yapısına uygun format:
    //   sessionId  → 0 (henüz oluşturulmadı, invite sonrası oluşacak)
    //   isFromCreateGroup → true  (redirect guard'ın isValid kontrolü için gerekli)
    //   groupData  → grup oluşturma bilgileri
    final data = {
      'isFromCreateGroup': true,
      'groupData': {
        'groupName': finalGroupName,
        'maxParticipants': maxParticipants,
        'privacy': selectedPrivacy,
        'destination': plan?.endLabel ?? curL10n.noRouteSelected,
        'ridingStyle': selectedRidingStyle,
        'difficulty': selectedDifficulty,
        'description': descriptionText.isNotEmpty
            ? descriptionText
            : curL10n.notSpecified,
        'startDateTime': _selectedStart.toIso8601String(),
        // Başlangıç (planlayıcıdan veya varsayılan)
        'startLatitude': plan?.startLat ?? 0.0,
        'startLongitude': plan?.startLng ?? 0.0,
        'startLocation': plan?.startLabel ?? curL10n.noRouteSelected,
        // Hedef (planlayıcıdan veya varsayılan)
        'endLatitude': plan?.endLat ?? 0.0,
        'endLongitude': plan?.endLng ?? 0.0,
        'endLocation': plan?.endLabel ?? curL10n.noRouteSelected,
        // Ortak rota (seçilen alternatif + duraklar gömülü)
        'routeGeometry': plan?.routeGeometry,
        'routeProfile': plan?.profile,
        'routeDistanceMeters': plan?.distanceMeters,
        'routeDurationSeconds': plan?.durationSeconds,
        'estimatedDistanceKm': plan?.distanceKm ?? 0.0,
        'estimatedDurationMinutes': plan?.durationMinutes ?? 0,
      },
    };

    setState(() => _proceeding = false);
    if (!mounted) return;
    context.push('/communication/invite', extra: data);
  }

  /// Harita planlama modunu aç; dönen [RoutePlanResult]'ı sakla. Mevcut plan
  /// varsa onunla (düzenleme) açılır.
  Future<void> _planRoute() async {
    final plan = _routePlan;
    RoutePlannerArgs? args;
    if (plan != null) {
      args = RoutePlannerArgs(
        start: LocationEntity(
          point: mb.Point(
            coordinates: mb.Position(plan.startLng, plan.startLat),
          ),
          label: plan.startLabel,
        ),
        end: LocationEntity(
          point: mb.Point(coordinates: mb.Position(plan.endLng, plan.endLat)),
          label: plan.endLabel,
        ),
        stops: plan.stops
            .map(
              (s) => LocationEntity(
                point: mb.Point(coordinates: mb.Position(s.lng, s.lat)),
                label: s.label ?? '',
              ),
            )
            .toList(),
      );
    }
    final result = await context.push<RoutePlanResult>(
      '/communication/route-planner',
      extra: args,
    );
    if (result != null && mounted) {
      setState(() => _routePlan = result);
    }
  }

  Future<void> _pickStartDateTime() async {
    final now = DateTime.now();
    final initialDate = _selectedStart.isBefore(now) ? now : _selectedStart;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedStart),
    );
    if (time == null || !mounted) return;
    setState(() {
      _selectedStart = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  /// Ay adları elle listelenmez — intl aktif dilin kısaltmalarını verir.
  String _formatStart(DateTime d) => DateFormat(
    'd MMM yyyy, HH:mm',
    Localizations.localeOf(context).languageCode,
  ).format(d);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final padding = MediaQuery.paddingOf(context);
    final topPadding = padding.top;
    final bottomPadding = padding.bottom;

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: bgColor,
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            // --- 1. Apple / Swiss Üst Bar ---
            Padding(
              padding: EdgeInsets.only(
                top: topPadding + 8,
                bottom: 10,
                left: 20,
                right: 20,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppFrostedButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.pop(),
                  ),
                  Text(
                    l10n.createRideGroup,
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

            // --- 2. Scroll Content & Floating Action ---
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(
                        top: 6.0,
                        bottom: bottomInset > 0
                            ? bottomInset + 88
                            : bottomPadding + 92,
                        left: 20.0,
                        right: 20.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),

                          _buildFieldLabel(l10n.groupName),
                          const SizedBox(height: 8),
                          AppInputField(
                            controller: _groupNameController,
                            hint: l10n.groupNameHint,
                            leadingIcon: Icons.group_rounded,
                          ),

                          const SizedBox(height: 18),

                          _buildFieldLabel(l10n.maxParticipants),
                          const SizedBox(height: 8),
                          _buildGlassDropdown(isDark),

                          const SizedBox(height: 18),

                          _buildFieldLabel(l10n.groupPrivacy),
                          const SizedBox(height: 8),
                          _buildAccordionSelector(
                            context: context,
                            isDark: isDark,
                            title: selectedPrivacy == 'Public'
                                ? l10n.pPublic
                                : l10n.pPrivate,
                            options: [l10n.pPublic, l10n.pPrivate],
                            onSelected: (val) => setState(
                              () => selectedPrivacy =
                                  val == l10n.pPublic ? 'Public' : 'Private',
                            ),
                          ),

                          const SizedBox(height: 18),

                          _buildFieldLabel(l10n.routeLabel),
                          const SizedBox(height: 8),
                          _buildRoutePlanCard(isDark),

                          const SizedBox(height: 18),

                          _buildFieldLabel(l10n.startDateAndTime),
                          const SizedBox(height: 8),
                          _buildDateTimeField(isDark),

                          const SizedBox(height: 18),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildFieldLabel(l10n.ridingStyle),
                                    const SizedBox(height: 8),
                                    _buildAccordionSelector(
                                      context: context,
                                      isDark: isDark,
                                      title: selectedRidingStyle == 'Sakin'
                                          ? l10n.chill
                                          : selectedRidingStyle == 'Tour'
                                              ? l10n.tour
                                              : selectedRidingStyle == 'Viraj'
                                                  ? l10n.fast
                                                  : l10n.city,
                                      options: [
                                        l10n.chill,
                                        l10n.tour,
                                        l10n.fast,
                                        l10n.city,
                                      ],
                                      onSelected: (val) => setState(
                                        () => selectedRidingStyle = val ==
                                                l10n.chill
                                            ? 'Sakin'
                                            : val == l10n.tour
                                                ? 'Tour'
                                                : val == l10n.fast
                                                    ? 'Viraj'
                                                    : 'Sehir',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildFieldLabel(l10n.difficulty),
                                    const SizedBox(height: 8),
                                    _buildAccordionSelector(
                                      context: context,
                                      isDark: isDark,
                                      title: selectedDifficulty == 'Beginner'
                                          ? l10n.beginner
                                          : selectedDifficulty == 'Intermediate'
                                              ? l10n.intermediate
                                              : selectedDifficulty == 'Advanced'
                                                  ? l10n.advanced
                                                  : l10n.expert,
                                      options: [
                                        l10n.beginner,
                                        l10n.intermediate,
                                        l10n.advanced,
                                        l10n.expert,
                                      ],
                                      onSelected: (val) => setState(
                                        () => selectedDifficulty = val ==
                                                l10n.beginner
                                            ? 'Beginner'
                                            : val == l10n.intermediate
                                                ? 'Intermediate'
                                                : val == l10n.advanced
                                                    ? 'Advanced'
                                                    : 'Expert',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          _buildFieldLabel(l10n.description),
                          const SizedBox(height: 8),
                          AppInputField(
                            controller: _descriptionController,
                            hint: l10n.descriptionHint,
                            leadingIcon: Icons.description_rounded,
                            maxLines: 4,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- 3. Pinned Frosted Glass Bottom Dock ---
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: bottomInset > 0 ? bottomInset : 0,
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                        child: Container(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            12,
                            20,
                            bottomInset > 0 ? 12 : bottomPadding + 14,
                          ),
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? AppColors.darkBackground
                                    : const Color(0xFFF6F6F8))
                                .withValues(alpha: isDark ? 0.68 : 0.72),
                            border: Border(
                              top: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.06),
                                width: 1,
                              ),
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: TextButton(
                              onPressed: _proceeding ? null : _onProceed,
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
                              child: _proceeding
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator.adaptive(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      l10n.inviteUsers,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildGlassDropdown(bool isDark) {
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
        child: DropdownButton<String>(
          value: selectedMaxParticipantsKey,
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
          items: participantOptions.keys.map((String key) {
            return DropdownMenuItem<String>(value: key, child: Text(key));
          }).toList(),
          onChanged: (newValue) {
            if (newValue != null) {
              HapticFeedback.selectionClick();
              setState(() => selectedMaxParticipantsKey = newValue);
            }
          },
        ),
      ),
    );
  }

  Widget _buildRoutePlanCard(bool isDark) {
    final plan = _routePlan;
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

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _planRoute();
        },
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: hairline, width: 1),
          ),
          child: plan == null
              ? Row(
                  children: [
                    Icon(Icons.route_rounded, size: 20, color: accentText),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)!.planRouteHint,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: secondaryText.withValues(alpha: 0.6),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _routeEndpointRow(
                      const Color(0xFF34C759),
                      plan.startLabel,
                      primaryText,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _routeEndpointRow(
                            const Color(0xFFFF453A),
                            plan.endLabel,
                            primaryText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkPrimarySoftFill
                                : AppColors.lightPrimarySoftFill,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            AppLocalizations.of(context)!.edit,
                            style: TextStyle(
                              color: accentText,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkNeutralSoftFill
                            : AppColors.lightNeutralSoftFill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${plan.distanceKm.toStringAsFixed(1)} km · ${plan.durationMinutes} dk'
                        '${plan.stops.isNotEmpty ? ' · ${plan.stops.length} durak' : ''}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: secondaryText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _routeEndpointRow(Color dotColor, String label, Color textColor) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMedium.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeField(bool isDark) {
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

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _pickStartDateTime();
        },
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: hairline, width: 1),
          ),
          child: Row(
            children: [
              Icon(Icons.event_rounded, size: 19, color: accentText),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _formatStart(_selectedStart),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          fontSize: 11.5,
        ),
      ),
    );
  }

  Widget _buildAccordionSelector({
    required BuildContext context,
    required bool isDark,
    required String title,
    required List<String> options,
    required Function(String) onSelected,
  }) {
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
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: hairline, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMedium.copyWith(
              color: primaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
          iconColor: softText,
          collapsedIconColor: secondaryText,
          children: options.map((opt) {
            final isOptSelected = opt == title;
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: isOptSelected ? softFill : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: Text(
                  opt,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isOptSelected ? softText : primaryText,
                    fontWeight:
                        isOptSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
                trailing: isOptSelected
                    ? Icon(Icons.check_rounded, size: 18, color: softText)
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(opt);
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
