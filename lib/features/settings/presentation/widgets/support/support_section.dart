import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_tile.dart';
import 'package:helmove/features/settings/presentation/widgets/structure/settings_section_header.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:helmove/l10n/app_localizations.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(title: AppLocalizations.of(context)!.support),

        SettingsTile(
          icon: Icons.feedback_outlined,
          title: AppLocalizations.of(context)!.sendFeedback,
          onTap: () => context.push('/feedback'),
        ),
        SettingsTile(
          icon: Icons.copyright_rounded,
          title: AppLocalizations.of(context)!.copyright,
          onTap: () => _openWebsite(
            context,
            'https://helmove.com/terms-of-use',
            AppLocalizations.of(context)!.copyright,
          ),
        ),
        SettingsTile(
          icon: Icons.privacy_tip_outlined,
          title: AppLocalizations.of(context)!.privacyPolicy,
          onTap: () => _openWebsite(
            context,
            'https://helmove.com/privacy-policy',
            AppLocalizations.of(context)!.privacyPolicy,
          ),
        ),
        SettingsTile(
          icon: Icons.info_outline_rounded,
          title: AppLocalizations.of(context)!.about,
          subtitle: _version.isNotEmpty
              ? 'v$_version'
              : AppLocalizations.of(context)!.loading,
          onTap: () => _openWebsite(
            context,
            'https://helmove.com',
            AppLocalizations.of(context)!.about,
          ),
        ),

        // Çıkış Butonu
        SettingsTile(
          icon: Icons.logout_rounded,
          title: AppLocalizations.of(context)!.logout,
          isDestructive: true,
          trailing: const SizedBox(),
          onTap: () => _showLogoutDialog(context),
        ),

        // Hesap silme — çıkışın hemen altında, App Store 5.1.1(v) gereği
        // uygulama içinden erişilebilir olmalı.
        SettingsTile(
          icon: Icons.person_remove_rounded,
          title: AppLocalizations.of(context)!.deleteAccountTile,
          subtitle: AppLocalizations.of(context)!.deleteAccountTileSubtitle,
          isDestructive: true,
          onTap: () => context.push('/delete-account'),
        ),
      ],
    );
  }

  void _openWebsite(BuildContext context, String url, String title) {
    context.push('/webview', extra: {'url': url, 'title': title});
  }

  /// Oturumu kapatıp giriş ekranına döner.
  ///
  /// [AuthProvider.logout] çağrılmadan yalnızca `/login`'e gitmek işe yaramıyor:
  /// token hâlâ geçerli olduğu için router'ın auth guard'ı kullanıcıyı anında
  /// `/homepage`'e geri atıyor ve çıkış hiç gerçekleşmiyordu.
  Future<void> _logout(BuildContext context) async {
    final router = GoRouter.of(context);
    await context.read<AuthProvider>().logout();
    router.go('/login');
  }

  void _showLogoutDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel, style: const TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _logout(context);
            },
            child: Text(
              l10n.logout,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
