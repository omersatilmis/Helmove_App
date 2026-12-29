import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/settings/presentation/widgets/account/account_section.dart';
import 'package:helmove/features/settings/presentation/widgets/app_settings/app_settings_section.dart';
import 'package:helmove/features/settings/presentation/widgets/experience/app_experience_section.dart';
import 'package:helmove/features/settings/presentation/widgets/privacy_location/privacy_section.dart';
import 'package:helmove/features/settings/presentation/widgets/support/support_section.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<SettingsBloc>(),
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const SizedBox.shrink();
    }

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: BlocListener<SettingsBloc, SettingsState>(
        listener: (context, state) {
          if (state.status == SettingsStatus.success) {
            final message = switch (state.successMessage) {
              SettingsSuccessMessage.privacyUpdated =>
                l10n.privacySettingsUpdated,
              SettingsSuccessMessage.unitsUpdated => l10n.unitSettingsUpdated,
              SettingsSuccessMessage.mapUpdated => l10n.mapSettingsUpdated,
              null => l10n.settingsOperationSuccess,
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
          } else if (state.status == SettingsStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  errorTextOr(state.errorMessage, l10n.settingsOperationError),
                ),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        child: Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            // Alt kısım şeffaf sistem navigasyon barının arkasına uzasın.
            bottom: false,
            child: Column(
              children: [
                // 1. ÖZEL BAŞLIK ALANI (HEADER)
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
                        size: 40,
                        iconSize: 20,
                        onTap: () => context.pop(),
                      ),
                      Text(
                        l10n.settings,
                        style: AppTextStyles.h3.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                // 2. AYARLAR İÇERİĞİ
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      20,
                      10,
                      20,
                      bottomInset + 40,
                    ),
                    child: const Column(
                      children: [
                        AccountSection(),
                        SizedBox(height: 4),
                        AppExperienceSection(),
                        SizedBox(height: 4),
                        AppSettingsSection(),
                        SizedBox(height: 4),
                        PrivacySection(),
                        SizedBox(height: 4),
                        SupportSection(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
