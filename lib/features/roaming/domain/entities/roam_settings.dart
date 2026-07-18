import '../../../../core/services/models/roam_payloads.dart';

/// Kullanıcının kalıcı gezinti ayarları (backend'de persist edilir).
class RoamSettings {
  final RoamVisibility visibility;
  final bool isGhost;
  final String? motoType;
  final String? ridingStyle;

  const RoamSettings({
    this.visibility = RoamVisibility.everyone,
    this.isGhost = false,
    this.motoType,
    this.ridingStyle,
  });

  RoamSettings copyWith({
    RoamVisibility? visibility,
    bool? isGhost,
    String? motoType,
    String? ridingStyle,
  }) {
    return RoamSettings(
      visibility: visibility ?? this.visibility,
      isGhost: isGhost ?? this.isGhost,
      motoType: motoType ?? this.motoType,
      ridingStyle: ridingStyle ?? this.ridingStyle,
    );
  }
}
