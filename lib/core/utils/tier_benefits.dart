import 'package:flutter/material.dart';
import 'package:helmove/core/enums/app_feature.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Bir abonelik seviyesinin kullanıcıya vaat ettiği tek satırlık fayda.
class TierBenefit {
  final IconData icon;
  final String label;

  /// Doluysa, bu satır kilitli özelliğe denk gelen upsell'de vurgulanır.
  final AppFeature? feature;

  const TierBenefit(this.icon, this.label, {this.feature});
}

/// Plan sayfası ve [TierUpsellSheet]'in paylaştığı fayda listesi.
///
/// Backend `plan.features` döndürdüğünde plan sayfasında o liste kazanır;
/// buradaki liste fallback ve upsell sheet içindir.
List<TierBenefit> benefitsFor(UserTier tier, AppLocalizations l10n) {
  return switch (tier) {
    UserTier.plus => [
      TierBenefit(
        Icons.route_outlined,
        l10n.planGpxTransfer,
        feature: AppFeature.gpxTransfer,
      ),
      TierBenefit(
        Icons.share_location_rounded,
        l10n.planLiveLocationShare,
        feature: AppFeature.liveLocationSharing,
      ),
      TierBenefit(
        Icons.mic_none_rounded,
        l10n.planVoiceIntercomTalk,
        feature: AppFeature.voiceIntercom,
      ),
      TierBenefit(Icons.group_add_rounded, l10n.planCreateGroupRide),
      TierBenefit(Icons.sos_rounded, l10n.planSosAlert),
      TierBenefit(Icons.motorcycle, l10n.planGarageUpToFive),
    ],
    UserTier.free => [
      TierBenefit(Icons.groups_rounded, l10n.group_ride_participation),
      TierBenefit(Icons.map_outlined, l10n.map_access),
      TierBenefit(Icons.headphones_rounded, l10n.planListenAndView),
      TierBenefit(Icons.motorcycle, l10n.planOneBike),
    ],
  };
}

/// Plan kartının backend'den özellik listesi gelmediğinde kullandığı düz metin
/// hâli — `PlanModel.features` `List<String>` beklediği için.
List<String> fallbackFeatureLabels(UserTier tier, AppLocalizations l10n) =>
    benefitsFor(tier, l10n).map((b) => b.label).toList();
