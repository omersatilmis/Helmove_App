import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/app_error_code_l10n.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../cubit/account_cubit.dart';

/// Donmuş veya silinmek üzere olan hesapla giriş yapıldığında gösterilir.
///
/// Kullanıcı burada iki şey yapabilir: hesabı geri yükleyip devam etmek ya da
/// çıkıp beklemek. Uygulamanın geri kalanına bu ekranı geçmeden girilmez —
/// aksi hâlde donmuş hesap sosyal alanlarda görünmeye devam ederdi.
class AccountRestorePage extends StatelessWidget {
  const AccountRestorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AccountCubit(sl())..loadStatus(),
      child: const _AccountRestoreView(),
    );
  }
}

class _AccountRestoreView extends StatelessWidget {
  const _AccountRestoreView();

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.'
      '${date.year}';

  Future<void> _signOut(BuildContext context) async {
    final router = GoRouter.of(context);
    await context.read<AuthProvider>().logout();
    router.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      // Geri tuşuyla uygulamaya sızmak mümkün olmamalı.
      canPop: false,
      child: BlocConsumer<AccountCubit, AccountState>(
        listener: (context, state) {
          if (state.errorMessage != null || state.errorCode != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  errorTextOr(
                    state.errorMessage,
                    state.errorCode?.text(l10n) ?? l10n.errUnknown,
                  ),
                ),
                backgroundColor: AppColors.error,
              ),
            );
            return;
          }

          if (state.lastAction == AccountAction.reactivated) {
            context.read<AccountCubit>().consumeAction();
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.accountRestoreSuccess)));
            context.go('/homepage');
          }
        },
        builder: (context, state) {
          final status = state.status;
          final pendingDeletion = status?.isDeletionScheduled ?? false;
          final scheduledAt = status?.deletionScheduledAt;
          final daysLeft = status?.daysUntilDeletion;

          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      pendingDeletion
                          ? Icons.hourglass_bottom_rounded
                          : Icons.ac_unit_rounded,
                      size: 64,
                      color: pendingDeletion
                          ? AppColors.error
                          : AppColors.primary,
                    ),
                    const SizedBox(height: 24),

                    Text(
                      pendingDeletion
                          ? l10n.accountPendingDeletionTitle
                          : l10n.accountFrozenTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      pendingDeletion
                          ? l10n.accountPendingDeletionBody(
                              scheduledAt == null
                                  ? '—'
                                  : _formatDate(scheduledAt),
                            )
                          : l10n.accountFrozenBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),

                    if (pendingDeletion && daysLeft != null) ...[
                      const SizedBox(height: 20),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            daysLeft <= 1
                                ? l10n.accountLastDayLeft
                                : l10n.accountDaysLeft(daysLeft),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 36),

                    FilledButton(
                      onPressed: state.isSubmitting
                          ? null
                          : () => context.read<AccountCubit>().reactivate(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: state.isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              l10n.accountRestoreAction,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    const SizedBox(height: 8),

                    TextButton(
                      onPressed: state.isSubmitting
                          ? null
                          : () => _signOut(context),
                      child: Text(
                        l10n.logout,
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
