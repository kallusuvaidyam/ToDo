import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../providers/onboarding_flow_provider.dart';
import '../widgets/steps/ob_goal_step.dart';
import '../widgets/steps/ob_identity_step.dart';
import '../widgets/steps/ob_preview_step.dart';
import '../widgets/steps/ob_struggle_step.dart';
import '../widgets/steps/ob_task_step.dart';
import '../widgets/steps/ob_welcome_step.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _step = 0;

  static const int _totalSteps = 6;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    if (step < 0 || step >= _totalSteps) return;
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() => _goTo(_step + 1);
  void _back() => _goTo(_step - 1);

  Future<void> _finish() async {
    final prefs = ref.read(sharedPrefsProvider);
    final profile = ref.read(onboardingFlowProvider);
    await prefs.setInt(AppConstants.dailyTaskGoalKey, profile.dailyGoal);
    await ref.read(onboardingProvider.notifier).complete();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0B1E),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          OBWelcomeStep(onNext: _next),
          OBIdentityStep(onNext: _next, onBack: _back),
          OBStruggleStep(onNext: _next, onBack: _back),
          OBGoalStep(onNext: _next, onBack: _back),
          OBPreviewStep(onNext: _next, onBack: _back),
          OBTaskStep(onBack: _back, onFinish: _finish),
        ],
      ),
    );
  }
}
