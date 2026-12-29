import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/about/about_section.dart';
import 'package:helmove/features/profile/presentation/widgets/tabs/about/bike_card_widget.dart';
import 'package:helmove/features/profile/domain/entities/motorcycle_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:helmove/features/profile/presentation/providers/profile_provider.dart';

class ProfileAboutTab extends StatefulWidget {
  final bool isOwnProfile;
  final int? viewedUserId;

  const ProfileAboutTab({
    super.key,
    required this.isOwnProfile,
    required this.viewedUserId,
  });

  @override
  State<ProfileAboutTab> createState() => _ProfileAboutTabState();
}

class _ProfileAboutTabState extends State<ProfileAboutTab>
    with AutomaticKeepAliveClientMixin {
  bool _isAddingNew = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (widget.isOwnProfile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ProfileProvider>().loadMotorcycles();
      });
    }
  }

  @override
  void didUpdateWidget(covariant ProfileAboutTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!oldWidget.isOwnProfile && widget.isOwnProfile) {
      context.read<ProfileProvider>().loadMotorcycles();
    }

    if (!widget.isOwnProfile && _isAddingNew) {
      setState(() {
        _isAddingNew = false;
      });
    }
  }

  void _addNewBike() {
    if (!widget.isOwnProfile) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isAddingNew = true;
    });
  }

  void _cancelAddNew() {
    setState(() {
      _isAddingNew = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return CustomScrollView(
      key: const PageStorageKey('about_tab'),
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // 1. BÖLÜM: Hakkımda
              AboutSection(isOwnProfile: widget.isOwnProfile),

              const SizedBox(height: 26),

              // 2. BÖLÜM: Garajım (sola hizalı ikonlu başlık)
              Row(
                children: [
                  Icon(
                    Icons.two_wheeler_rounded,
                    size: 20,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.myGarage,
                    style: AppTextStyles.h3.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.25,
                      color: primaryText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 3. BÖLÜM: Motor Kartları veya Boş Kesik Çizgili Kart
              Consumer<ProfileProvider>(
                builder: (context, provider, child) {
                  final bikes = widget.isOwnProfile
                      ? provider.motorcycles
                      : (provider.visitedProfile?.motorcycles ??
                            const <MotorcycleEntity>[]);

                  if (provider.isLoading &&
                      widget.isOwnProfile &&
                      bikes.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(child: CircularProgressIndicator.adaptive()),
                    );
                  }

                  if (bikes.isEmpty && !_isAddingNew) {
                    return _EmptyGarageCard(
                      isDark: isDark,
                      isOwnProfile: widget.isOwnProfile,
                      message: widget.isOwnProfile
                          ? l10n.noBikesYet
                          : l10n.userGarageEmpty,
                      buttonLabel: l10n.addBike,
                      onAddTap: _addNewBike,
                    );
                  }

                  return Column(
                    children: [
                      ...bikes.map((bike) {
                        return BikeCardWidget(
                          key: ValueKey(bike.id ?? bike.hashCode),
                          bike: bike,
                          readOnly: !widget.isOwnProfile,
                          onDelete: () {},
                        );
                      }),
                      if (_isAddingNew && widget.isOwnProfile)
                        BikeCardWidget(
                          key: const ValueKey('new_bike'),
                          bike: const MotorcycleEntity(brand: '', model: ''),
                          initialEdit: true,
                          onDelete: _cancelAddNew,
                          onSave: _cancelAddNew,
                        ),
                      if (widget.isOwnProfile && !_isAddingNew) ...[
                        const SizedBox(height: 14),
                        Center(
                          child: _AddBikePillButton(
                            isDark: isDark,
                            label: l10n.addBike,
                            onTap: _addNewBike,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),

              const SizedBox(height: 100),
            ]),
          ),
        ),
      ],
    );
  }
}

class _EmptyGarageCard extends StatelessWidget {
  final bool isDark;
  final bool isOwnProfile;
  final String message;
  final String buttonLabel;
  final VoidCallback onAddTap;

  const _EmptyGarageCard({
    required this.isDark,
    required this.isOwnProfile,
    required this.message,
    required this.buttonLabel,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final dashColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.14);
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return CustomPaint(
      painter: _DashedRoundedRectPainter(
        color: dashColor,
        radius: 20,
        strokeWidth: 1.1,
        dashLength: 5,
        gapLength: 4,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: cardBg.withValues(alpha: isDark ? 0.65 : 0.9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.two_wheeler_outlined,
              size: 42,
              color: secondaryText.withValues(alpha: 0.72),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: 14,
                color: secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
            if (isOwnProfile) ...[
              const SizedBox(height: 16),
              _AddBikePillButton(
                isDark: isDark,
                label: buttonLabel,
                onTap: onAddTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddBikePillButton extends StatelessWidget {
  final bool isDark;
  final String label;
  final VoidCallback onTap;

  const _AddBikePillButton({
    required this.isDark,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final border = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final text = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return TextButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add_rounded, size: 17),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
      style: TextButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: text,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: StadiumBorder(
          side: BorderSide(color: border, width: 1),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dashLength,
    required this.gapLength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.dashLength != dashLength ||
      old.gapLength != gapLength;
}
