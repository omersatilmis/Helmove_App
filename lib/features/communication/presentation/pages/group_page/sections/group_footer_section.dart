import 'package:flutter/material.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/l10n/app_localizations.dart';

class GroupFooterSection extends StatelessWidget {
  final ColorScheme colorScheme;
  final VoidCallback onLeave;

  const GroupFooterSection({
    super.key,
    required this.colorScheme,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          AppFrostedTextButton(
            text: l10n.leaveRide,
            onPressed: onLeave,
            height: 42,
            backgroundColor: colorScheme.error.withValues(alpha: 0.1),
            textColor: colorScheme.error,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.rideSafeWarning,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
