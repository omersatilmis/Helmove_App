import 'package:helmove/l10n/app_localizations.dart';

/// Uygulamanın ilk açılışında gösterilen tek bir tanıtım kartı.
///
/// Görseller normalde backend'den (`GET /api/onboarding/slides`) gelir; internet
/// yoksa uygulama paketindeki düşük çözünürlüklü kopyalar kullanılır. Bu ayrımı
/// [isLocalAsset] taşır — widget'ın hangi image provider'ı kuracağını belirler.
class OnboardingSlide {
  final String lightImagePath;
  final String darkImagePath;
  final String title;
  final String description;

  /// true ise yollar `assets/...` altındaki fallback görselleri gösterir.
  final bool isLocalAsset;

  const OnboardingSlide({
    required this.lightImagePath,
    required this.darkImagePath,
    required this.title,
    required this.description,
    this.isLocalAsset = false,
  });

  /// Aktif temaya göre gösterilecek görselin yolu.
  String imagePathFor({required bool isDark}) =>
      isDark && darkImagePath.isNotEmpty ? darkImagePath : lightImagePath;

  /// Backend erişilemediğinde kullanılan gömülü kartlar.
  ///
  /// Görseller 640px WebP'dir (toplam ~70 KB); tam çözünürlüklü sürümleri
  /// backend'de durur. Metinler aktif dile göre üretilir — bu yüzden liste
  /// `const` değil, [AppLocalizations] alan bir fonksiyondur.
  static List<OnboardingSlide> fallbackFor(AppLocalizations l10n) => [
    OnboardingSlide(
      lightImagePath: 'assets/images/onboarding/onboarding-1-light.webp',
      darkImagePath: 'assets/images/onboarding/onboarding-1-dark.webp',
      title: l10n.onboarding1Title,
      description: l10n.onboarding1Description,
      isLocalAsset: true,
    ),
    OnboardingSlide(
      lightImagePath: 'assets/images/onboarding/onboarding-2-light.webp',
      darkImagePath: 'assets/images/onboarding/onboarding-2-dark.webp',
      title: l10n.onboarding2Title,
      description: l10n.onboarding2Description,
      isLocalAsset: true,
    ),
    OnboardingSlide(
      lightImagePath: 'assets/images/onboarding/onboarding-3-light.webp',
      darkImagePath: 'assets/images/onboarding/onboarding-3-dark.webp',
      title: l10n.onboarding3Title,
      description: l10n.onboarding3Description,
      isLocalAsset: true,
    ),
  ];
}
