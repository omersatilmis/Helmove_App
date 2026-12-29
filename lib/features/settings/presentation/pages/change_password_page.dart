import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_frosted_button.dart';
import '../../../../core/widgets/app_input_field.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'package:helmove/l10n/app_localizations.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final email = authProvider.currentUser?.email ?? "";
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.userInfoNotFound)),
      );
      return;
    }

    final success = await authProvider.resetPassword(
      email: email,
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
      confirmNewPassword: _confirmPasswordController.text,
    );

    if (mounted) {
      if (success) {
        _showSuccessDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authProvider.errorMessage ?? l10n.passwordUpdateFailed,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSuccessDialog() {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(l10n.success),
        content: Text(l10n.passwordUpdatedMessage),
        actions: [
          TextButton(
            onPressed: () {
              context.read<AuthProvider>().logout();
              while (context.canPop()) {
                context.pop();
              }
              context.go('/login');
            },
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppFrostedButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.pop(),
                  ),
                  Text(
                    l10n.changePassword,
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.passwordStrengthHint,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),

                      AppInputField(
                        controller: _currentPasswordController,
                        type: AppInputType.password,
                        label: l10n.currentPasswordLabel,
                        hint: l10n.currentPasswordHint,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n.currentPasswordRequired;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      AppInputField(
                        controller: _newPasswordController,
                        type: AppInputType.newPassword,
                        label: l10n.newPasswordLabel,
                        hint: l10n.newPasswordHint,
                        validator: (value) {
                          if (value == null || value.length < 6) {
                            return l10n.passwordTooShort;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      AppInputField(
                        controller: _confirmPasswordController,
                        type: AppInputType.newPassword,
                        label: l10n.confirmNewPasswordLabel,
                        hint: l10n.confirmNewPasswordHint,
                        validator: (value) {
                          if (value != _newPasswordController.text) {
                            return l10n.passwordsDoNotMatch;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 28),

                      SizedBox(
                        height: 52,
                        child: TextButton(
                          onPressed: authProvider.isLoading ? null : _submit,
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
                          child: authProvider.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator.adaptive(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  l10n.updatePasswordButton,
                                  style: AppTextStyles.medium.copyWith(
                                    color: isDark
                                        ? AppColors.darkPrimarySoftText
                                        : AppColors.lightPrimarySoftText,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
