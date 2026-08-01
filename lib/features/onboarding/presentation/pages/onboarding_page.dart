import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:helmove/core/widgets/app_button.dart';
import 'package:helmove/core/di/injection_container.dart';

import '../../domain/entities/onboarding_slide.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Uygulamanın ilk açılış ekranı.
///
/// Kartların görselleri uygulama paketine gömülmez; backend'den gelir ve
/// `cached_network_image` ile cihazda cache'lenir. İnternet yoksa gömülü
/// düşük çözünürlüklü kopyalar gösterilir.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OnboardingBloc>()..add(const LoadOnboardingSlides()),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatefulWidget {
  const _OnboardingView();

  @override
  State<_OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<_OnboardingView> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  /// Kartlar geldikten sonra bir kez çalışır; sonraki sayfaların görselleri
  /// kaydırmadan önce indirilir, böylece geçişte boş kare görünmez.
  bool _didPrecache = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }


  /// Gösterilecek kartlar: backend'den gelenler, yoksa gömülü fallback.
  ///
  /// Fallback metinleri aktif dile bağlı olduğu için burada (context'li)
  /// üretilir; repository yalnızca boş liste ile "fallback'e düş" der.
  List<OnboardingSlide> _slidesFor(
    BuildContext context,
    OnboardingState state,
  ) {
    if (state.slides.isNotEmpty) return state.slides;
    if (state.status != OnboardingStatus.ready) return const [];
    return OnboardingSlide.fallbackFor(AppLocalizations.of(context)!);
  }

  void _precacheSlides(List<OnboardingSlide> slides) {
    if (_didPrecache || slides.isEmpty) return;
    _didPrecache = true;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    for (final slide in slides) {
      final path = slide.imagePathFor(isDark: isDark);
      if (path.isEmpty) continue;

      final provider = slide.isLocalAsset
          ? AssetImage(path) as ImageProvider
          : CachedNetworkImageProvider(path);

      // Hata durumunda sessizce geç — görsel zaten itemBuilder'da
      // errorWidget ile korunuyor.
      precacheImage(provider, context, onError: (_, _) {});
    }
  }

  Future<void> _onFinish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_shown', true);
    if (mounted) {
      context.go('/pre-auth');
    }
  }

  void _onNext(int slideCount) {
    if (_currentPage < slideCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return BlocConsumer<OnboardingBloc, OnboardingState>(
      listener: (context, state) {
        if (state.status == OnboardingStatus.ready) {
          _precacheSlides(_slidesFor(context, state));
        }
      },
      builder: (context, state) {
        final slides = _slidesFor(context, state);

        // Kartlar gelene kadar sade bir bekleme ekranı — genelde tek kare sürer,
        // fallback listesi zaten anında hazır.
        if (slides.isEmpty) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Stack(
            children: [
              // Ana İçerik (PageView)
              PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final onboard = slides[index];
                  final isDark = theme.brightness == Brightness.dark;

                  return Stack(
                    children: [
                      // Üst Kısım: Resim ve Gradient Maske
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: size.height * 0.6,
                        child: ShaderMask(
                          shaderCallback: (rect) {
                            return LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black,
                                Colors.black.withValues(alpha: 0.8),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.6, 1.0],
                            ).createShader(
                              Rect.fromLTRB(0, 0, rect.width, rect.height),
                            );
                          },
                          blendMode: BlendMode.dstIn,
                          child: _SlideImage(
                            slide: onboard,
                            isDark: isDark,
                          ),
                        ),
                      ),

                      // Alt Kısım: Metinler
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: size.height * 0.45,
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(height: 20),
                              Text(
                                onboard.title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                onboard.description,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),

              // Üst Kontroller: AppLocalizations.of(context)!.skipAction Butonu
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextButton(
                      onPressed: _onFinish,
                      child: Text(
                        AppLocalizations.of(context)!.skipAction,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Alt Kontroller: Sayfa Göstergesi ve Buton
              Positioned(
                bottom: 40,
                left: 32,
                right: 32,
                child: Column(
                  children: [
                    // Sayfa Göstergesi (Indicator)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        slides.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 6,
                          width: _currentPage == index ? 24 : 6,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.2,
                                  ),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Ana Buton
                    AppButton(
                      text: _currentPage == slides.length - 1
                          ? AppLocalizations.of(context)!.startNow
                          : AppLocalizations.of(context)!.nextAction,
                      isFullWidth: true,
                      size: AppButtonSize.large,
                      // Son kartta ikon yok — yalnızca AppLocalizations.of(context)!.startNow yazısı.
                      icon: _currentPage == slides.length - 1
                          ? null
                          : Icons.arrow_forward_rounded,
                      iconRight: true,
                      onPressed: () => _onNext(slides.length),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Kartın görselini kaynağına göre asset ya da cache'li network olarak çizer.
class _SlideImage extends StatelessWidget {
  final OnboardingSlide slide;
  final bool isDark;

  const _SlideImage({required this.slide, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final path = slide.imagePathFor(isDark: isDark);

    if (slide.isLocalAsset) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(context),
      );
    }

    return CachedNetworkImage(
      imageUrl: path,
      fit: BoxFit.cover,
      // Görsel inerken düz bir yüzey göster; spinner tam ekran alanda
      // dikkat dağıtıcı oluyor.
      placeholder: (context, url) => _placeholder(context, showIcon: false),
      errorWidget: (context, url, error) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context, {bool showIcon = true}) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      child: showIcon
          ? Icon(Icons.image, size: 80, color: theme.colorScheme.outline)
          : null,
    );
  }
}
