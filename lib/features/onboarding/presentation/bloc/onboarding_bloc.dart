import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/onboarding_repository.dart';
import 'onboarding_event.dart';
import 'onboarding_state.dart';

class OnboardingBloc extends Bloc<OnboardingEvent, OnboardingState> {
  final OnboardingRepository _repository;

  OnboardingBloc(this._repository) : super(const OnboardingState()) {
    on<LoadOnboardingSlides>(_onLoadSlides);
  }

  Future<void> _onLoadSlides(
    LoadOnboardingSlides event,
    Emitter<OnboardingState> emit,
  ) async {
    emit(state.copyWith(status: OnboardingStatus.loading));

    // Repository ağ hatasını yutup fallback döndüğü için burada try/catch yok.
    final slides = await _repository.getSlides();

    emit(state.copyWith(status: OnboardingStatus.ready, slides: slides));
  }
}
