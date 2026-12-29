// About kısmı için Apple / Swiss kart tasarımı

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:provider/provider.dart';
import 'package:helmove/features/profile/presentation/providers/profile_provider.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:helmove/l10n/app_localizations.dart';

class AboutSection extends StatefulWidget {
  final bool isOwnProfile;

  const AboutSection({super.key, required this.isOwnProfile});

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  bool _isEditing = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AboutSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isOwnProfile && _isEditing) {
      setState(() {
        _isEditing = false;
      });
    }
  }

  void _startEditing(String currentBio) {
    HapticFeedback.selectionClick();
    setState(() {
      _isEditing = true;
      _controller.text = currentBio;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<ProfileProvider>();
    final bio = widget.isOwnProfile
        ? (provider.profile?.bio ?? '')
        : (provider.visitedProfile?.bio ?? '');
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.aboutMe,
              style: AppTextStyles.h3.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.25,
                color: primaryText,
              ),
            ),
            _isEditing
                ? _buildEditActions(isDark)
                : _buildViewActions(isDark, bio),
          ],
        ),
        const SizedBox(height: 10),
        _isEditing
            ? _buildEditField()
            : _buildViewCard(context, isDark, bio, l10n),
      ],
    );
  }

  Widget _buildViewActions(bool isDark, String currentBio) {
    if (!widget.isOwnProfile) return const SizedBox.shrink();
    final accent = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _startEditing(currentBio),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(Icons.edit_rounded, color: accent, size: 19),
        ),
      ),
    );
  }

  Widget _buildEditActions(bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: _deleteAbout,
          icon: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: isDark
                ? AppColors.darkDangerSoftText
                : AppColors.lightDangerSoftText,
          ),
        ),
        IconButton(
          onPressed: () => setState(() => _isEditing = false),
          icon: Icon(
            Icons.close_rounded,
            size: 20,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        IconButton(
          onPressed: _saveAbout,
          icon: const Icon(
            Icons.check_rounded,
            size: 21,
            color: Color(0xFF34C759),
          ),
        ),
      ],
    );
  }

  Future<void> _saveAbout() async {
    if (!widget.isOwnProfile) return;

    final provider = context.read<ProfileProvider>();
    final success = await provider.updateProfile(bio: _controller.text.trim());

    if (success && mounted) {
      setState(() {
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.aboutInfoUpdated),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: const Color(0xFF1F3D2B),
        ),
      );
    }
  }

  Future<void> _deleteAbout() async {
    if (!widget.isOwnProfile) return;

    final provider = context.read<ProfileProvider>();
    final success = await provider.updateProfile(bio: '');

    if (success && mounted) {
      setState(() {
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.aboutInfoDeleted),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
    }
  }

  Widget _buildViewCard(
    BuildContext context,
    bool isDark,
    String bio,
    AppLocalizations l10n,
  ) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final addInfoLabel =
        Localizations.localeOf(context).languageCode == 'tr'
            ? 'Bilgi ekle'
            : 'Add info';

    final isEmpty = bio.trim().isEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hairline, width: 1),
      ),
      child: isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.noAboutInfoYet,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontSize: 14,
                    color: secondaryText,
                  ),
                ),
                if (widget.isOwnProfile) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _startEditing(''),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 17, color: accent),
                        const SizedBox(width: 5),
                        Text(
                          addInfoLabel,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            )
          : Text(
              bio,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: 14.5,
                height: 1.5,
                color: primaryText,
              ),
            ),
    );
  }

  Widget _buildEditField() {
    return AppInputField(
      controller: _controller,
      maxLines: null,
      minLines: 3,
      hint: 'Kendinizden bahsedin...',
    );
  }
}
