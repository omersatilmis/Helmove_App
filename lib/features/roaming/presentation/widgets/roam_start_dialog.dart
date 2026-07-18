import 'package:flutter/material.dart';

import '../../../../core/services/models/roam_payloads.dart';

/// Gezinti modu başlatılırken görünürlük seçimi + gizlilik açıklaması.
/// Seçilen görünürlüğü döndürür; iptal edilirse null.
Future<RoamVisibility?> showRoamStartDialog(BuildContext context) {
  final theme = Theme.of(context);
  final cs = theme.colorScheme;

  return showDialog<RoamVisibility>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Icon(Icons.radar_rounded, color: Color(0xFF00C853)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Gezinti Modu',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Yakındaki sürücüleri haritada gör; onlar da seni görsün. '
            'Konumun yaklaşık olarak (yaklaşık 250 m hassasiyetle) paylaşılır, '
            'gerçek konumun asla gösterilmez.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurface.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Seni kimler görebilsin?',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          _VisibilityOption(
            icon: Icons.public_rounded,
            title: 'Herkes',
            subtitle: 'Gezinti modundaki tüm sürücüler',
            onTap: () =>
                Navigator.of(dialogContext).pop(RoamVisibility.everyone),
          ),
          const SizedBox(height: 8),
          _VisibilityOption(
            icon: Icons.people_rounded,
            title: 'Sadece Arkadaşlar',
            subtitle: 'Yalnızca arkadaş listen',
            onTap: () =>
                Navigator.of(dialogContext).pop(RoamVisibility.friends),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Vazgeç'),
        ),
      ],
    ),
  );
}

class _VisibilityOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _VisibilityOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.onSurface.withValues(alpha: 0.1)),
            color: cs.onSurface.withValues(alpha: 0.03),
          ),
          child: Row(
            children: [
              Icon(icon, color: cs.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: cs.onSurface.withValues(alpha: 0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
