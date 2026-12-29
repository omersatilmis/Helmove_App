import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_section_header.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_tile.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

class SupportSection extends StatefulWidget {
  const SupportSection({super.key});

  @override
  State<SupportSection> createState() => _SupportSectionState();
}

class _SupportSectionState extends State<SupportSection> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = info.version;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(title: l10n.support),

        // Geri Bildirim Gönder — Apple / Swiss Soft Tinted öne çıkan aksiyon kartı
        _FeedbackActionCard(
          isDark: isDark,
          title: l10n.sendFeedback,
          onTap: () {
            HapticFeedback.selectionClick();
            context.push('/feedback');
          },
        ),

        SettingsTile(
          icon: Icons.copyright_rounded,
          title: l10n.copyright,
          onTap: () => _openWebsite(
            context,
            'https://helmove.com/terms-of-use',
            l10n.copyright,
          ),
        ),
        SettingsTile(
          icon: Icons.privacy_tip_rounded,
          title: l10n.privacyPolicy,
          onTap: () => _openWebsite(
            context,
            'https://helmove.com/privacy-policy',
            l10n.privacyPolicy,
          ),
        ),
        SettingsTile(
          icon: Icons.info_outline_rounded,
          title: l10n.about,
          subtitle: _version.isNotEmpty ? 'v$_version' : l10n.loading,
          onTap: () => _openWebsite(context, 'https://helmove.com', l10n.about),
        ),

        // Çıkış Butonu
        SettingsTile(
          icon: Icons.logout_rounded,
          title: l10n.logout,
          isDestructive: true,
          trailing: const SizedBox.shrink(),
          onTap: () => _showLogoutDialog(context),
        ),

        // Hesap silme
        SettingsTile(
          icon: Icons.person_remove_rounded,
          title: l10n.deleteAccountTile,
          subtitle: l10n.deleteAccountTileSubtitle,
          isDestructive: true,
          onTap: () => context.push('/delete-account'),
        ),
      ],
    );
  }

  void _openWebsite(BuildContext context, String url, String title) {
    context.push('/webview', extra: {'url': url, 'title': title});
  }

  Future<void> _logout(BuildContext context) async {
    final router = GoRouter.of(context);
    await context.read<AuthProvider>().logout();
    router.go('/login');
  }

  void _showLogoutDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final dangerFill = isDark
        ? AppColors.darkDangerSoftFill
        : AppColors.lightDangerSoftFill;
    final dangerBorder = isDark
        ? AppColors.darkDangerSoftBorder
        : AppColors.lightDangerSoftBorder;
    final dangerText = isDark
        ? AppColors.darkDangerSoftText
        : AppColors.lightDangerSoftText;
    final neutralFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final neutralText = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: hairline, width: 1),
        ),
        title: Text(
          l10n.logout,
          style: AppTextStyles.h3.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.lightTextPrimary,
          ),
        ),
        content: Text(
          l10n.logoutConfirm,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: TextButton.styleFrom(
                    backgroundColor: neutralFill,
                    foregroundColor: neutralText,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: StadiumBorder(
                      side: BorderSide(color: neutralBorder, width: 1),
                    ),
                  ),
                  child: Text(
                    l10n.cancel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _logout(context);
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: dangerFill,
                    foregroundColor: dangerText,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: StadiumBorder(
                      side: BorderSide(color: dangerBorder, width: 1),
                    ),
                  ),
                  child: Text(
                    l10n.logout,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackActionCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final VoidCallback onTap;

  const _FeedbackActionCard({
    required this.isDark,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final softFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: softFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: softBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: softText,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.medium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                      letterSpacing: -0.15,
                      color: softText,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: softText.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
