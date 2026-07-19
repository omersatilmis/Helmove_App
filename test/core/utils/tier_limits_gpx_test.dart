import 'package:flutter_test/flutter_test.dart';

import 'package:helmove/core/enums/app_feature.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/core/utils/tier_limits.dart';

void main() {
  group('GPX tier matrisi', () {
    test('free erişemez', () {
      expect(TierLimits.canTransferGpx(UserTier.free), isFalse);
      expect(AppFeature.gpxTransfer.isAvailableFor(UserTier.free), isFalse);
    });

    test('plus erişir', () {
      expect(TierLimits.canTransferGpx(UserTier.plus), isTrue);
      expect(AppFeature.gpxTransfer.isAvailableFor(UserTier.plus), isTrue);
    });

    test('pro da erişir (üst tier alt tierin hakkını kapsar)', () {
      expect(TierLimits.canTransferGpx(UserTier.pro), isTrue);
      expect(AppFeature.gpxTransfer.isAvailableFor(UserTier.pro), isTrue);
    });

    test('AppFeature ve TierLimits aynı sonucu verir', () {
      for (final tier in UserTier.values) {
        expect(
          TierLimits.canTransferGpx(tier),
          AppFeature.gpxTransfer.isAvailableFor(tier),
          reason: '$tier için iki kaynak uyuşmuyor',
        );
      }
    });
  });
}
