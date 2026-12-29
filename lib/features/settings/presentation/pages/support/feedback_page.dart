import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:helmove/core/constants/feedback_enums.dart';
import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/error/failure_l10n.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/help/domain/entities/feedback_entity.dart';
import 'package:helmove/features/help/presentation/bloc/help_bloc.dart';
import 'package:helmove/features/help/presentation/bloc/help_event.dart';
import 'package:helmove/features/help/presentation/bloc/help_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  FeedbackCategory _selectedCategory = FeedbackCategory.general;
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _submitFeedback(BuildContext context) {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    final title = _titleController.text.trim();
    final message = _controller.text.trim();
    final l10n = AppLocalizations.of(context)!;

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.validationTitle),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
      return;
    }

    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.validationMessage),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
      return;
    }

    context.read<HelpBloc>().add(
      SendFeedbackEvent(
        FeedbackEntity(
          category: _selectedCategory,
          title: title,
          content: message,
          status: FeedbackStatus.newStatus,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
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
    final softBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final softText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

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
      child: BlocProvider(
        create: (context) => sl<HelpBloc>(),
        child: BlocListener<HelpBloc, HelpState>(
          listener: (context, state) {
            final messenger = ScaffoldMessenger.of(context);
            if (state.status == HelpStatus.success) {
              Navigator.pop(context);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(l10n.feedbackSuccess),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: const Color(0xFF1F3D2B),
                ),
              );
            } else if (state.status == HelpStatus.failure) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    l10n.feedbackError(
                      errorTextOr(state.errorMessage, l10n.unknownError),
                    ),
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
            appBar: AppBar(
              backgroundColor: bgColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              leadingWidth: 64,
              leading: Center(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: AppFrostedButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    size: 40,
                    iconSize: 20,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ),
              title: Text(
                l10n.sendFeedback,
                style: AppTextStyles.h3.copyWith(
                  color: primaryText,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              centerTitle: true,
            ),
            body: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                10,
                20,
                MediaQuery.paddingOf(context).bottom + 36,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Soft Tinted Bilgi Bannerı
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: softFill,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: softBorder, width: 1),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: softText,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.feedbackInfo,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontSize: 13.5,
                              height: 1.4,
                              color: primaryText.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _SectionLabel(
                    text: l10n.selectCategory,
                    color: secondaryText,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: FeedbackCategory.values.map((category) {
                      final isSelected = _selectedCategory == category;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategory = category);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? category.color.withValues(
                                    alpha: isDark ? 0.2 : 0.14,
                                  )
                                : cardBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isSelected
                                  ? category.color.withValues(alpha: 0.55)
                                  : hairline,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                category.icon,
                                size: 16,
                                color: isSelected
                                    ? category.color
                                    : secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                category.localizedLabel(l10n),
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? (isDark
                                            ? Colors.white
                                            : AppColors.lightTextPrimary)
                                      : primaryText.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 24),
                  _SectionLabel(text: l10n.writeTitle, color: secondaryText),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: hairline, width: 1),
                    ),
                    child: TextField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      cursorColor: softText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 15,
                        color: primaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.writeTitleHint,
                        hintStyle: AppTextStyles.bodyMedium.copyWith(
                          fontSize: 15,
                          color: secondaryText.withValues(alpha: 0.7),
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                  _SectionLabel(text: l10n.writeMessage, color: secondaryText),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: hairline, width: 1),
                    ),
                    child: TextField(
                      controller: _controller,
                      minLines: 5,
                      maxLines: 10,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      cursorColor: softText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 15,
                        height: 1.45,
                        color: primaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.writeMessageHint,
                        hintStyle: AppTextStyles.bodyMedium.copyWith(
                          fontSize: 15,
                          color: secondaryText.withValues(alpha: 0.7),
                        ),
                        filled: false,
                        isCollapsed: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),
                  BlocBuilder<HelpBloc, HelpState>(
                    builder: (context, state) {
                      final isLoading = state.status == HelpStatus.loading;
                      return SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () => _submitFeedback(context),
                          style: TextButton.styleFrom(
                            backgroundColor: softFill,
                            disabledBackgroundColor: softFill,
                            foregroundColor: softText,
                            disabledForegroundColor: softText.withValues(
                              alpha: 0.6,
                            ),
                            shape: StadiumBorder(
                              side: BorderSide(color: softBorder, width: 1),
                            ),
                          ),
                          child: isLoading
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator.adaptive(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      softText,
                                    ),
                                  ),
                                )
                              : Text(
                                  l10n.send,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.bodySmall.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}
