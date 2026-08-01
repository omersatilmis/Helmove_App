import '../entities/onboarding_slide.dart';

abstract class OnboardingRepository {
  /// Backend'deki açılış kartlarını getirir.
  ///
  /// Ağ hatası durumunda BOŞ liste döner; çağıran taraf
  /// [OnboardingSlide.fallbackFor] ile gömülü kartlara düşer —
  /// onboarding ilk açılış ekranı olduğu için hiçbir koşulda boş kalmamalı.
  Future<List<OnboardingSlide>> getSlides();
}
