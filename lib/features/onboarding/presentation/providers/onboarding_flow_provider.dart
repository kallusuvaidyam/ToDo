import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/onboarding_profile.dart';

class OnboardingFlowNotifier extends Notifier<OnboardingProfile> {
  @override
  OnboardingProfile build() => const OnboardingProfile();

  void setIdentity(String value) => state = state.copyWith(identity: value);
  void setStruggle(String value) => state = state.copyWith(struggle: value);
  void setDailyGoal(int value) => state = state.copyWith(dailyGoal: value);
}

final onboardingFlowProvider =
    NotifierProvider<OnboardingFlowNotifier, OnboardingProfile>(
  OnboardingFlowNotifier.new,
);
