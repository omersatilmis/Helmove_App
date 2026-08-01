import 'package:helmove/core/enums/user_tier.dart';

class TierLimits {
  TierLimits._();

  static const int _freeMotorcycleLimit = 1;
  static const int _plusMotorcycleLimit = 5;

  static int motorcycleLimit(UserTier tier) => switch (tier) {
    UserTier.free => _freeMotorcycleLimit,
    UserTier.plus => _plusMotorcycleLimit,
  };

  static bool canAddMotorcycle(UserTier tier, int currentCount) =>
      currentCount < motorcycleLimit(tier);

  /// Grup içinde canlı sesli iletişim (mikrofon). Plus ve üzeri.
  static bool canUseVoiceIntercom(UserTier tier) => tier.isPlus;

  static bool canSendSos(UserTier tier) => tier.isPlus;

  static bool canShareLiveLocation(UserTier tier) => tier.isPlus;

  /// GPX dosyası içe/dışa aktarma (rota alışverişi). Plus ve üzeri.
  static bool canTransferGpx(UserTier tier) => tier.isPlus;
}
