import 'package:flutter/foundation.dart';

import '../../domain/entities/onboarding_slide.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../api/onboarding_api.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  final OnboardingApi _api;

  OnboardingRepositoryImpl(this._api);

  @override
  Future<List<OnboardingSlide>> getSlides() async {
    try {
      final models = await _api.getSlides();

      // Boş liste "gömülü kartlara düş" sinyalidir. Fallback metinleri aktif
      // dile bağlı olduğu için burada üretilemez — kararı UI verir
      // (OnboardingSlide.fallbackFor).
      return models.map((m) => m.toEntity()).toList();
    } catch (e) {
      debugPrint('[Onboarding] Kartlar alınamadı, fallback kullanılıyor: $e');
      return const [];
    }
  }
}
