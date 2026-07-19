import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/utils/tier_limits.dart';
import 'package:helmove/core/widgets/tier_upsell_sheet.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';

/// GPX içe/dışa aktarma için Plus kontrolü — import butonu ve dört export
/// girişi aynı metni ve davranışı paylaşsın diye tek noktada toplanmıştır.
///
/// Erişim varsa `true`, yoksa upsell sheet'ini gösterip `false` döner.
/// Bu yalnızca UX bariyeridir; asıl doğrulama sunucuda yapılır
/// (`POST /api/saved-routes/import` → 403).
Future<bool> ensureGpxAccess(BuildContext context) async {
  final tier = context.read<AuthProvider>().currentUser?.tier ?? UserTier.free;
  if (TierLimits.canTransferGpx(tier)) return true;

  await TierUpsellSheet.show(
    context,
    requiredTier: UserTier.plus,
    icon: Icons.route_outlined,
    featureTitle: 'GPX Rota Aktarımı',
    featureDescription:
        'Dışarıdan GPX rotalarını helmove\'a aktar, kendi sürüşlerini '
        'Garmin, Strava veya arkadaşlarınla paylaş.',
  );
  return false;
}
