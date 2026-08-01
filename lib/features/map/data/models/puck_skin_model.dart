import '../../domain/entities/puck_skin.dart';

/// `GET /api/puck-skins` yanıtındaki tek varyant.
class PuckSkinModel {
  final String key;
  final String name;
  final String? description;
  final String? groupKey;
  final String? groupName;
  final String? colorHex;
  final String imageUrl;
  final String previewImageUrl;
  final String? modelUrl;
  final double? modelScale;
  final bool isPremium;
  final bool isDefault;
  final bool isUnlocked;
  final bool isSelected;

  const PuckSkinModel({
    required this.key,
    required this.name,
    required this.imageUrl,
    required this.previewImageUrl,
    this.description,
    this.groupKey,
    this.groupName,
    this.colorHex,
    this.modelUrl,
    this.modelScale,
    this.isPremium = false,
    this.isDefault = false,
    this.isUnlocked = true,
    this.isSelected = false,
  });

  factory PuckSkinModel.fromJson(Map<String, dynamic> json) {
    final image = (json['imageUrl'] ?? '').toString();
    final preview = (json['previewImageUrl'] ?? '').toString();

    return PuckSkinModel(
      key: (json['key'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      groupKey: json['groupKey']?.toString(),
      groupName: json['groupName']?.toString(),
      colorHex: json['colorHex']?.toString(),
      imageUrl: image,
      previewImageUrl: preview.isEmpty ? image : preview,
      modelUrl: json['modelUrl']?.toString(),
      modelScale: (json['modelScale'] as num?)?.toDouble(),
      isPremium: json['isPremium'] == true,
      isDefault: json['isDefault'] == true,
      isUnlocked: json['isUnlocked'] != false,
      isSelected: json['isSelected'] == true,
    );
  }

  PuckSkin toEntity() => PuckSkin(
    key: key,
    name: name,
    description: description,
    groupKey: groupKey,
    groupName: groupName,
    colorHex: colorHex,
    imageUrl: imageUrl,
    previewImageUrl: previewImageUrl,
    modelUrl: modelUrl,
    modelScale: modelScale,
    isPremium: isPremium,
    isDefault: isDefault,
    isUnlocked: isUnlocked,
    isSelected: isSelected,
  );
}
