import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ob_gradient_bg.dart';
import '../ob_progress_bar.dart';
import '../ob_choice_card.dart';
import '../ob_cta_button.dart';
import '../../providers/onboarding_flow_provider.dart';

class OBStruggleStep extends ConsumerWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;
  const OBStruggleStep({super.key, required this.onNext, required this.onBack});

  static const _options = [
    _Opt('⏰', 'Procrastination', 'Starting is the hardest part', 'procrastination'),
    _Opt('🎯', 'Focus', 'Distractions are everywhere', 'focus'),
    _Opt('🔄', 'Consistency', 'Breaking the streak too often', 'consistency'),
    _Opt('⌛', 'Time Management', 'There\'s never enough time', 'time'),
    _Opt('📝', 'Forgetting', 'It slips through the cracks', 'forgetting'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onboardingFlowProvider);

    return OBGradientBg(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const OBProgressBar(step: 2, totalSteps: 5),
              const SizedBox(height: 28),
              _BackButton(onBack: onBack),
              const SizedBox(height: 24),

              const Text(
                'What\'s your\nbiggest challenge?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1.18,
                  letterSpacing: -0.8,
                ),
              )
                  .animate()
                  .fadeIn(duration: 500.ms)
                  .slideX(
                    begin: -0.08,
                    end: 0,
                    duration: 500.ms,
                    curve: Curves.easeOutCubic,
                  ),

              const SizedBox(height: 8),

              Text(
                'We\'ll help you conquer it, one task at a time.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.52),
                  fontSize: 15,
                ),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 24),

              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: _options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final opt = _options[i];
                    return SizedBox(
                      height: 72,
                      child: OBChoiceCard(
                        emoji: opt.emoji,
                        title: opt.title,
                        subtitle: opt.subtitle,
                        isSelected: profile.struggle == opt.value,
                        animationDelay: 120 + i * 65,
                        horizontal: true,
                        onTap: () => ref
                            .read(onboardingFlowProvider.notifier)
                            .setStruggle(opt.value),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              AnimatedOpacity(
                opacity: profile.struggle != null ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: OBCtaButton(
                  label: 'Continue',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: profile.struggle != null ? onNext : null,
                ),
              ),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _Opt {
  final String emoji;
  final String title;
  final String subtitle;
  final String value;
  const _Opt(this.emoji, this.title, this.subtitle, this.value);
}

class _BackButton extends StatelessWidget {
  final VoidCallback onBack;
  const _BackButton({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onBack,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: const Icon(
          Icons.arrow_back_rounded,
          color: Colors.white70,
          size: 20,
        ),
      ),
    );
  }
}
