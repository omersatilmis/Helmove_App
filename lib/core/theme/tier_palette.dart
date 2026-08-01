import 'package:flutter/material.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/theme/app_colors.dart';

/// Abonelik seviyelerinin tek görsel kaynağı.
///
/// Daha önce tier renkleri upsell sheet'i ve plan sayfasında ayrı ayrı
/// hard-code ediliyordu (cyan Plus / kırmızı Pro) ve marka turuncusuyla
/// çelişiyordu. Plus artık altın-amber, Pro derin turuncu-kızıl: ikisi de
/// [AppColors.primary] ailesinden, birbirinden ayırt edilebilir tonlarda.
class TierPalette {
  /// Buton/halo dolgularında kullanılan degrade.
  final List<Color> gradient;

  /// İkon ve kenarlık gibi küçük vurgular. **Metin için doğrudan
  /// kullanılmaz** — bkz. [textAccent].
  final Color accent;

  final String label;

  const TierPalette._({
    required this.gradient,
    required this.accent,
    required this.label,
  });

  /// Plus — altın/amber. Free'den net ayrılır, Pro'dan daha açıktır.
  static const TierPalette plus = TierPalette._(
    gradient: [Color(0xFFFFC947), Color(0xFFFF8F00)],
    accent: Color(0xFFFFA000),
    label: 'Plus',
  );

  /// Free — dark paletin sıcak grileri.
  static const TierPalette free = TierPalette._(
    gradient: [Color(0xFF57534E), Color(0xFF3F3B38)],
    accent: Color(0xFF78716C),
    label: '',
  );

  static TierPalette of(UserTier tier) => switch (tier) {
    UserTier.plus => plus,
    UserTier.free => free,
  };

  Color get gradientStart => gradient.first;

  LinearGradient linearGradient({
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) => LinearGradient(colors: gradient, begin: begin, end: end);

  /// Metin için güvenli accent. Altın (#FFA000) aydınlık zeminde okunmaz;
  /// light temada koyu turuncuya düşülür, dark temada altın korunur.
  Color textAccent(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) return accent;
    return switch (label) {
      'Plus' => const Color(0xFFB45309), // koyu amber — beyaz üstünde okunur
      _ => const Color(0xFF57534E),
    };
  }
}
