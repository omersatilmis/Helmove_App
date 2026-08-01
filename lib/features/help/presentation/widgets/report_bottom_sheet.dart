import 'package:flutter/material.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../../../../core/constants/report_enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/entities/report_entity.dart';
import '../bloc/help_bloc.dart';
import '../bloc/help_event.dart';
import '../bloc/help_state.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/constants/report_enums_l10n.dart';

class ReportBottomSheet extends StatelessWidget {
  final String targetId;
  final ReportTargetType targetType;

  const ReportBottomSheet({
    super.key,
    required this.targetId,
    required this.targetType,
  });

  static Future<void> show(
    BuildContext context, {
    required String targetId,
    required ReportTargetType targetType,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // Sheet, kabuğun (StatefulShellRoute) iç navigator'ında değil kök
      // navigator'da açılmalı; aksi halde alt menü sheet'in üstünde kalıyor ve
      // "Şikayet Et" butonu barın arkasında görünmez oluyordu.
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReportBottomSheet(
        targetId: targetId,
        targetType: targetType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // showModalBottomSheet yeni bir route bağlamı açar; HelpBloc'u burada sağlıyoruz.
    return BlocProvider(
      create: (_) => sl<HelpBloc>(),
      child: _ReportContent(targetId: targetId, targetType: targetType),
    );
  }
}

class _ReportContent extends StatefulWidget {
  final String targetId;
  final ReportTargetType targetType;

  const _ReportContent({required this.targetId, required this.targetType});

  @override
  State<_ReportContent> createState() => _ReportContentState();
}

class _ReportContentState extends State<_ReportContent> {
  ReportCategory _selectedCategory = ReportCategory.spam;
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  void _submitReport() {
    final l10n = AppLocalizations.of(context)!;
    final report = ReportEntity(
      targetId: widget.targetId,
      targetType: widget.targetType,
      category: _selectedCategory,
      description: _descriptionController.text.trim().isEmpty
          ? l10n.categoryPrefix(_selectedCategory.label(l10n))
          : _descriptionController.text.trim(),
      status: ReportStatus.pending,
    );
    context.read<HelpBloc>().add(CreateReportEvent(report));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mediaQuery = MediaQuery.of(context);
    // useSafeArea yalnızca üst/sol/sağ'ı korur; sheet alt kenara kadar uzanır.
    // Bu yüzden home indicator payını içerik kendisi eklemeli, yoksa gönder
    // butonu ekranın en altına yapışıyor. Klavye açıkken padding.bottom 0'a
    // düştüğü için viewInsets ile çift sayım da olmaz.
    final bottomInset = mediaQuery.viewInsets.bottom;
    final safeBottom = mediaQuery.padding.bottom;

    return BlocListener<HelpBloc, HelpState>(
      listener: (context, state) {
        if (state.status == HelpStatus.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.successMessage ?? l10n.reportSuccess),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        } else if (state.status == HelpStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorTextOr(state.errorMessage, l10n.reportError)),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1C1C1C),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset + safeBottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Row(
              children: [
                Icon(widget.targetType.icon, color: Colors.white70, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.reportDetailed(widget.targetType.label(l10n)),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.reportDescription,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 24),

            // Category Selection
            Text(
              l10n.selectReason,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<ReportCategory>(
                  value: _selectedCategory,
                  dropdownColor: const Color(0xFF252525),
                  isExpanded: true,
                  icon: const Icon(
                      Icons.keyboard_arrow_down, color: Colors.white54),
                  items: ReportCategory.values.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Row(
                        children: [
                          Icon(category.icon,
                              color: category.color, size: 18),
                          const SizedBox(width: 12),
                          Text(
                            category.label(l10n),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 15),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCategory = value);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Description
            Text(
              l10n.additionalInfo,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            AppInputField(
              controller: _descriptionController,
              maxLines: 3,
              hint: l10n.explainSituation,
              radius: 16,
            ),
            const SizedBox(height: 32),

            // Submit Button
            BlocBuilder<HelpBloc, HelpState>(
              builder: (context, state) {
                final isLoading = state.status == HelpStatus.loading;
                return ElevatedButton(
                  onPressed: isLoading ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3040),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n.sendReport,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                );
              },
            ),
          ],
        ),
        ),
      ),
    );
  }
}
