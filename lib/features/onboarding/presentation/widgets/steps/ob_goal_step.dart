import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ob_gradient_bg.dart';
import '../ob_progress_bar.dart';
import '../ob_cta_button.dart';
import '../../providers/onboarding_flow_provider.dart';

class OBGoalStep extends ConsumerWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;
  const OBGoalStep({super.key, required this.onNext, required this.onBack});

  static const _goals = [
    _Goal('✨', 'Focused', 3, 'Quality over quantity'),
    _Goal('⚖️', 'Balanced', 5, 'Steady daily progress'),
    _Goal('🔥', 'Ambitious', 8, 'High achiever mode'),
    _Goal('🚀', 'Beast Mode', 12, 'Absolutely unstoppable'),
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
              const OBProgressBar(step: 3, totalSteps: 5),
              const SizedBox(height: 28),
              _BackButton(onBack: onBack),
              const SizedBox(height: 24),

              const Text(
                'Set your\ndaily target.',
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
                'How many tasks do you want to complete each day?',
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
                  children: _goals.indexed
                      .map(
                        (e) => _GoalCard(
                          goal: e.$2,
                          isSelected: profile.dailyGoal == e.$2.count,
                          animationDelay: 120 + e.$1 * 70,
                          onTap: () {
                            ref
                                .read(onboardingFlowProvider.notifier)
                                .setDailyGoal(e.$2.count);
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

              OBCtaButton(
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: onNext,
              ).animate(delay: 400.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _Goal {
  final String emoji;
  final String label;
  final int count;
  final String subtitle;
  const _Goal(this.emoji, this.label, this.count, this.subtitle);
}

class _GoalCard extends StatefulWidget {
  final _Goal goal;
  final bool isSelected;
  final VoidCallback onTap;
  final int animationDelay;

  const _GoalCard({
    required this.goal,
    required this.isSelected,
    required this.onTap,
    required this.animationDelay,
  });

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final g = widget.goal;
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : (widget.isSelected ? 1.04 : 1.0),
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected
                  ? const Color(0xFF7C3AED)
                  : Colors.white.withValues(alpha: 0.12),
              width: widget.isSelected ? 2 : 1,
            ),
            gradient: widget.isSelected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.42),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(g.emoji, style: const TextStyle(fontSize: 34)),
                const SizedBox(height: 10),
                // Task count — the key visual
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${g.count}',
                      style: TextStyle(
                        color: widget.isSelected
                            ? Colors.white
                            : const Color(0xFFA78BFA),
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'tasks',
                      style: TextStyle(
                        color: widget.isSelected
                            ? Colors.white.withValues(alpha: 0.75)
                            : Colors.white.withValues(alpha: 0.40),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  g.label,
                  style: TextStyle(
                    color: widget.isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  g.subtitle,
                  style: TextStyle(
                    color: widget.isSelected
                        ? Colors.white.withValues(alpha: 0.75)
                        : Colors.white.withValues(alpha: 0.40),
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: widget.animationDelay))
        .fadeIn(duration: 500.ms)
        .slideY(begin: 0.18, end: 0, duration: 500.ms, curve: Curves.easeOutCubic);
  }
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
        child: const Icon(Icons.arrow_back_rounded, color: Colors.white70, size: 20),
      ),
    );
  }
}
