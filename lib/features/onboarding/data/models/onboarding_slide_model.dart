import '../../domain/entities/onboarding_slide.dart';

/// `GET /api/onboarding/slides` yanıtındaki tek kart.
class OnboardingSlideModel {
  final int id;
  final String lightImageUrl;
  final String darkImageUrl;
  final String title;
  final String description;
  final int sortOrder;

  const OnboardingSlideModel({
    required this.id,
    required this.lightImageUrl,
    required this.darkImageUrl,
    required this.title,
    required this.description,
    required this.sortOrder,
  });

  factory OnboardingSlideModel.fromJson(Map<String, dynamic> json) {
    final light = (json['lightImageUrl'] ?? '').toString();
    final dark = (json['darkImageUrl'] ?? '').toString();

    return OnboardingSlideModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      lightImageUrl: light,
      // Backend koyu tema görseli tanımlı değilse açık temayı döner; yine de
      // boş gelirse burada da aynı davranışı garantiliyoruz.
      darkImageUrl: dark.isEmpty ? light : dark,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  OnboardingSlide toEntity() => OnboardingSlide(
    lightImagePath: lightImageUrl,
    darkImagePath: darkImageUrl,
    title: title,
    description: description,
    isLocalAsset: false,
  );
}
