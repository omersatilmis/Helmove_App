import 'package:equatable/equatable.dart';

abstract class OnboardingEvent extends Equatable {
  const OnboardingEvent();

  @override
  List<Object?> get props => [];
}

/// Açılış kartlarını backend'den yükler.
class LoadOnboardingSlides extends OnboardingEvent {
  const LoadOnboardingSlides();
}
