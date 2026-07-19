import '../enums/user_tier.dart';

enum AppFeature {
  /// Voice intercom microphone (talking in a group). Plus and above.
  voiceIntercom(UserTier.plus),

  /// Sending/Sharing routes to the group
  routeSharing(UserTier.plus),

  /// Live in-app navigation rendering (Mapbox)
  inAppNavigation(UserTier.pro),

  /// Advanced analytics/ride history
  advancedStats(UserTier.pro),

  /// Sharing a live-location link so others can follow the ride on a map
  liveLocationSharing(UserTier.plus),

  /// Importing routes from / exporting rides to GPX files
  gpxTransfer(UserTier.plus);

  final UserTier minTier;
  const AppFeature(this.minTier);

  /// Checks if the given [tierIndex] has access to this feature.
  bool isAvailableForTierIndex(int tierIndex) => tierIndex >= minTier.tierIndex;

  /// Checks if the given [tier] has access to this feature.
  bool isAvailableFor(UserTier tier) => isAvailableForTierIndex(tier.tierIndex);
}
