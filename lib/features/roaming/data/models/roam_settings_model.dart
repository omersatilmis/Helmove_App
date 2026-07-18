import '../../../../core/services/models/roam_payloads.dart';
import '../../domain/entities/roam_settings.dart';

class RoamSettingsModel extends RoamSettings {
  const RoamSettingsModel({
    super.visibility,
    super.isGhost,
    super.motoType,
    super.ridingStyle,
  });

  factory RoamSettingsModel.fromJson(Map<String, dynamic> json) {
    return RoamSettingsModel(
      visibility: RoamVisibility.fromWire(
        (json['visibility'] ?? json['Visibility'])?.toString(),
      ),
      isGhost: json['isGhost'] == true || json['IsGhost'] == true,
      motoType: (json['motoType'] ?? json['MotoType'])?.toString(),
      ridingStyle: (json['ridingStyle'] ?? json['RidingStyle'])?.toString(),
    );
  }

  factory RoamSettingsModel.fromEntity(RoamSettings settings) {
    return RoamSettingsModel(
      visibility: settings.visibility,
      isGhost: settings.isGhost,
      motoType: settings.motoType,
      ridingStyle: settings.ridingStyle,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'visibility': visibility.wireValue,
      'isGhost': isGhost,
      if (motoType != null) 'motoType': motoType,
      if (ridingStyle != null) 'ridingStyle': ridingStyle,
    };
  }
}
