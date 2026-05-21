import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ob_gradient_bg.dart';
import '../ob_progress_bar.dart';
import '../ob_choice_card.dart';
import '../ob_cta_button.dart';
import '../../providers/onboarding_flow_provider.dart';

class OBIdentityStep extends ConsumerWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;
  const OBIdentityStep({super.key, required this.onNext, required this.onBack});

  static const _options = [
    _Opt('🎓', 'Student', 'Master your studies', 'student'),
    _Opt('💻', 'Developer', 'Ship faster, stress less', 'developer'),
    _Opt('🚀', 'Freelancer', 'Own your time & income', 'freelancer'),
    _Opt('🌱', 'Personal', 'Grow every single day', 'personal'),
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
              const OBProgressBar(step: 1, totalSteps: 5),
              const SizedBox(height: 28),
              _BackButton(onBack: onBack),
              const SizedBox(height: 24),

              const Text(
                'What best\ndescribes you?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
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
                'We\'ll tailor your experience just for you.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.52),
                  fontSize: 15,
                ),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 28),

              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  physics: const NeverScrollableScrollPhysics(),
                  children: _options.indexed
                      .map(
                        (e) => OBChoiceCard(
                          emoji: e.$2.emoji,
                          title: e.$2.title,
                          subtitle: e.$2.subtitle,
                          isSelected: profile.identity == e.$2.value,
                          animationDelay: 120 + e.$1 * 75,
                          onTap: () {
                            ref
                                .read(onboardingFlowProvider.notifier)
                                .setIdentity(e.$2.value);
                            Future.delayed(
                              const Duration(milliseconds: 350),
                              onNext,
                            );
                          },
                        ),
                      )
                      .toList(),
                ),
              ),

              const SizedBox(height: 12),

              AnimatedOpacity(
                opacity: profile.identity != null ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: OBCtaButton(
                  label: 'Continue',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: profile.identity != null ? onNext : null,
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
