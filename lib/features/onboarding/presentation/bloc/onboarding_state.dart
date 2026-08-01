import 'package:equatable/equatable.dart';

import '../../domain/entities/onboarding_slide.dart';

enum OnboardingStatus { initial, loading, ready }

/// Onboarding hiçbir zaman `failure` durumuna düşmez: ağ hatasında repository
/// gömülü kartları döndüğü için ekran her koşulda dolu gelir.
class OnboardingState extends Equatable {
  final OnboardingStatus status;
  final List<OnboardingSlide> slides;

  const OnboardingState({
    this.status = OnboardingStatus.initial,
    this.slides = const [],
  });

  OnboardingState copyWith({
    OnboardingStatus? status,
    List<OnboardingSlide>? slides,
  }) {
    return OnboardingState(
      status: status ?? this.status,
      slides: slides ?? this.slides,
    );
  }

  @override
  List<Object?> get props => [status, slides];
}
