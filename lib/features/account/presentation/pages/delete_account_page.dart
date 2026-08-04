import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/app_error_code_l10n.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/l10n/app_localizations.dart';

import '../../data/models/account_status_model.dart';
import '../cubit/account_cubit.dart';
import '../widgets/account_reason_l10n.dart';
import '../widgets/manage_subscription_link.dart';

/// Ayarlar → "Hesabı sil".
///
/// Ekran bilinçli olarak <b>önce dondurmayı</b> öneriyor: kullanıcıların büyük
/// kısmı geri dönüyor ve dondurma her iki taraf için de geri alınabilir.
/// Silme yine de tam olarak mevcut — sadece ikinci sırada ve onaylı.
class DeleteAccountPage extends StatelessWidget {
  const DeleteAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AccountCubit(sl())..loadStatus(),
      child: const _DeleteAccountView(),
    );
  }
}

class _DeleteAccountView extends StatefulWidget {
  const _DeleteAccountView();

  @override
  State<_DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<_DeleteAccountView> {
  final _passwordController = TextEditingController();
  final _feedbackController = TextEditingController();

  AccountDeletionReason? _reason;
  bool _confirmed = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ Eylemler

  Future<void> _freeze(AccountStatusModel? status) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<AccountCubit>();

    if (!_ensurePassword(status, l10n)) return;

    final confirmed = await _confirm(
      title: l10n.accountFreezeConfirmTitle,
      body: l10n.accountFreezeConfirmBody,
      cta: l10n.accountFreezeConfirmCta,
      destructive: false,
    );
    if (!confirmed) return;

    await cubit.deactivate(password: _passwordController.text.trim());
  }

  Future<void> _delete(AccountStatusModel? status) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<AccountCubit>();
    final messenger = ScaffoldMessenger.of(context);

    if (_reason == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.accountReasonRequired)));
      return;
    }
    if (!_ensurePassword(status, l10n)) return;

    final graceDays = status?.gracePeriodDays ?? 30;
    final scheduled = DateTime.now().add(Duration(days: graceDays));

    final confirmed = await _confirm(
      title: l10n.accountDeleteConfirmTitle,
      body: l10n.accountDeleteConfirmBody(_formatDate(scheduled)),
      cta: l10n.accountDeleteConfirmCta,
      destructive: true,
    );
    if (!confirmed) return;

    final feedback = _feedbackController.text.trim();
    await cubit.requestDeletion(
      reason: _reason!,
      password: _passwordController.text.trim(),
      feedback: feedback.isEmpty ? null : feedback,
    );
  }

  /// Şifreli hesapta alan boşsa isteği hiç göndermeyip anında geri bildirim verir.
  bool _ensurePassword(AccountStatusModel? status, AppLocalizations l10n) {
    final needsPassword = status?.hasPassword ?? true;
    if (!needsPassword) return true;
    if (_passwordController.text.trim().isNotEmpty) return true;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.accountPasswordRequired)));
    return false;
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String cta,
    required bool destructive,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              cta,
              style: TextStyle(
                color: destructive ? AppColors.error : AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// İşlem başarılı: oturumu kapat ve girişe dön.
  ///
  /// Sunucu zaten tüm refresh token'ları iptal ediyor; istemcide de temizlemezsek
  /// uygulama elindeki geçersiz token'la 401 döngüsüne giriyor.
  Future<void> _signOutAndLeave(String message) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final auth = context.read<AuthProvider>();

    await auth.logout();

    messenger.showSnackBar(SnackBar(content: Text(message)));
    router.go('/login');
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.'
      '${date.year}';

  // -------------------------------------------------------------------- Build

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<AccountCubit, AccountState>(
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

        switch (state.lastAction) {
          case AccountAction.deactivated:
            context.read<AccountCubit>().consumeAction();
            _signOutAndLeave(l10n.accountFreezeSuccess);
          case AccountAction.deletionRequested:
            context.read<AccountCubit>().consumeAction();
            final date = state.status?.deletionScheduledAt;
            _signOutAndLeave(
              l10n.accountDeletionRequestedSuccess(
                date == null ? '—' : _formatDate(date),
              ),
            );
          case AccountAction.reactivated:
          case AccountAction.none:
            break;
        }
      },
      builder: (context, state) {
        final status = state.status;
        final graceDays = status?.gracePeriodDays ?? 30;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(l10n.accountPageTitle),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: theme.colorScheme.onSurface,
          ),
          body: AbsorbPointer(
            absorbing: state.isSubmitting,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (status?.hasActiveSubscription ?? false) ...[
                    _SubscriptionWarning(endsAt: status?.subscriptionEndsAt),
                    const SizedBox(height: 20),
                  ],

                  _FreezeCard(
                    isBusy: state.isSubmitting,
                    onFreeze: () => _freeze(status),
                  ),
                  const SizedBox(height: 28),

                  _SectionTitle(l10n.accountDeleteSectionTitle),
                  const SizedBox(height: 12),
                  _WhatHappensCard(graceDays: graceDays),
                  const SizedBox(height: 24),

                  _SectionTitle(l10n.accountDeleteReasonTitle),
                  const SizedBox(height: 12),
                  _ReasonPicker(
                    selected: _reason,
                    onChanged: (value) => setState(() => _reason = value),
                  ),
                  const SizedBox(height: 20),

                  AppInputField(
                    controller: _feedbackController,
                    label: l10n.accountDeleteFeedbackLabel,
                    helperText: l10n.accountDeleteFeedbackHint,
                    minLines: 3,
                    maxLines: 5,
                  ),

                  if (status?.hasPassword ?? true) ...[
                    const SizedBox(height: 20),
                    AppInputField(
                      controller: _passwordController,
                      type: AppInputType.password,
                      label: l10n.accountPasswordLabel,
                      helperText: l10n.accountPasswordHelper,
                    ),
                  ],

                  const SizedBox(height: 12),
                  CheckboxListTile(
                    value: _confirmed,
                    onChanged: (value) =>
                        setState(() => _confirmed = value ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.error,
                    title: Text(
                      l10n.accountDeleteConfirmCheckbox(graceDays),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (_confirmed && !state.isSubmitting)
                          ? () => _delete(status)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: state.isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.delete_forever_rounded),
                      label: Text(
                        l10n.accountDeleteAction,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────── Parçalar

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

/// Silmeden önce gösterilen, kayıpsız alternatif.
class _FreezeCard extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onFreeze;

  const _FreezeCard({required this.isBusy, required this.onFreeze});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.ac_unit_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.accountFreezeCardTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.accountFreezeCardBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: isBusy ? null : onFreeze,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                l10n.accountFreezeAction,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhatHappensCard extends StatelessWidget {
  final int graceDays;

  const _WhatHappensCard({required this.graceDays});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final steps = <(IconData, String)>[
      (Icons.visibility_off_rounded, l10n.accountDeleteStepFreeze),
      (Icons.history_rounded, l10n.accountDeleteStepWait(graceDays)),
      (Icons.delete_sweep_rounded, l10n.accountDeleteStepPurge(graceDays)),
      (Icons.block_rounded, l10n.accountDeleteStepFinal),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.accountDeleteWhatHappens,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          for (final (icon, text) in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReasonPicker extends StatelessWidget {
  final AccountDeletionReason? selected;
  final ValueChanged<AccountDeletionReason?> onChanged;

  const _ReasonPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      // RadioGroup, seçili değeri ve değişimi tek yerden yönetiyor;
      // RadioListTile üzerindeki groupValue/onChanged Flutter 3.32'de kaldırıldı.
      child: RadioGroup<AccountDeletionReason>(
        groupValue: selected,
        onChanged: onChanged,
        child: Column(
          children: [
            for (final reason in AccountDeletionReason.selectable)
              RadioListTile<AccountDeletionReason>(
                value: reason,
                activeColor: AppColors.primary,
                dense: true,
                title: Text(
                  reason.label(l10n),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Mağaza aboneliği sunucudan iptal edilemez — kullanıcıyı doğru yere yollar.
class _SubscriptionWarning extends StatelessWidget {
  final DateTime? endsAt;

  const _SubscriptionWarning({this.endsAt});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.accountSubscriptionWarningTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.accountSubscriptionWarningBody,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => openStoreSubscriptions(),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(l10n.accountManageSubscription),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.warning,
                padding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
