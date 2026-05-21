class OnboardingProfile {
  final String? identity;
  final String? struggle;
  final int dailyGoal;

  const OnboardingProfile({
    this.identity,
    this.struggle,
    this.dailyGoal = 5,
  });

  OnboardingProfile copyWith({
    String? identity,
    String? struggle,
    int? dailyGoal,
  }) =>
      OnboardingProfile(
        identity: identity ?? this.identity,
        struggle: struggle ?? this.struggle,
        dailyGoal: dailyGoal ?? this.dailyGoal,
      );
}
