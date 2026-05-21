import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ob_gradient_bg.dart';
import '../ob_progress_bar.dart';
import '../ob_cta_button.dart';
import '../../providers/onboarding_flow_provider.dart';

class OBPreviewStep extends ConsumerWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;
  const OBPreviewStep({super.key, required this.onNext, required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onboardingFlowProvider);

    return OBGradientBg(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const OBProgressBar(step: 4, totalSteps: 5),
              const SizedBox(height: 28),
              _BackButton(onBack: onBack),
              const SizedBox(height: 24),

              const Text(
                'A sneak peek at\nyour future.',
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
                  .slideX(begin: -0.08, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),

              const SizedBox(height: 8),

              Text(
                'This is what your productive self looks like.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.52), fontSize: 15),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 28),

              // Dashboard card
              _DashboardCard(dailyGoal: profile.dailyGoal)
                  .animate(delay: 200.ms)
                  .fadeIn(duration: 600.ms)
                  .slideY(begin: 0.12, end: 0, duration: 600.ms, curve: Curves.easeOutCubic),

              const SizedBox(height: 28),

              OBCtaButton(
                label: 'I want this!',
                icon: Icons.arrow_forward_rounded,
                onPressed: onNext,
              ).animate(delay: 500.ms).fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0, duration: 400.ms),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final int dailyGoal;
  const _DashboardCard({required this.dailyGoal});

  @override
  Widget build(BuildContext context) {
    final completed = (dailyGoal * 0.75).round().clamp(1, dailyGoal);
    final progress = completed / dailyGoal;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Top row: streak + score
              const Row(
                children: [
                  _StatBubble(
                    icon: '🔥',
                    value: '7',
                    label: 'day streak',
                    color: Color(0xFFF59E0B),
                  ),
                  Spacer(),
                  _StatBubble(
                    icon: '⚡',
                    value: '87',
                    label: 'score',
                    color: Color(0xFF7C3AED),
                    animate: true,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Progress ring + tasks label
              Row(
                children: [
                  _ProgressRing(progress: progress, completed: completed, total: dailyGoal),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today\'s Progress',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: completed),
                          duration: const Duration(milliseconds: 1200),
                          curve: Curves.easeOut,
                          builder: (_, v, __) => Text(
                            '$v of $dailyGoal tasks done',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Mini progress bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(alpha: 0.12),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              _divider(),
              const SizedBox(height: 16),

              // Fake tasks
              const _FakeTask(title: 'Morning deep work session', done: true, delay: 300),
              const SizedBox(height: 10),
              const _FakeTask(title: 'Review quarterly goals', done: true, delay: 450),
              const SizedBox(height: 10),
              const _FakeTask(title: 'Team standup meeting', done: false, delay: 600),

              const SizedBox(height: 16),
              _divider(),
              const SizedBox(height: 14),

              // Categories row
              Row(
                children: [
                  Text(
                    'Categories',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  const _CategoryChip(label: 'Work', color: Color(0xFF7C3AED)),
                  const SizedBox(width: 6),
                  const _CategoryChip(label: 'Health', color: Color(0xFF10B981)),
                  const SizedBox(width: 6),
                  const _CategoryChip(label: 'Learn', color: Color(0xFFF59E0B)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              Colors.white.withValues(alpha: 0.10),
              Colors.transparent,
            ],
          ),
        ),
      );
}

class _StatBubble extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  final Color color;
  final bool animate;

  const _StatBubble({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              animate
                  ? TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: int.parse(value)),
                      duration: const Duration(milliseconds: 1400),
                      curve: Curves.easeOut,
                      builder: (_, v, __) => Text(
                        '$v',
                        style: TextStyle(
                          color: color,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  : Text(
                      value,
                      style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
              Text(
                label,
                style: TextStyle(
                  color: color.withValues(alpha: 0.70),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double progress;
  final int completed;
  final int total;
  const _ProgressRing({required this.progress, required this.completed, required this.total});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CircularProgressIndicator(
              value: v,
              strokeWidth: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.10),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
              strokeCap: StrokeCap.round,
            ),
          ),
          Text(
            '${(progress * 100).round()}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FakeTask extends StatelessWidget {
  final String title;
  final bool done;
  final int delay;
  const _FakeTask({required this.title, required this.done, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? const Color(0xFF7C3AED) : Colors.transparent,
            border: Border.all(
              color: done ? const Color(0xFF7C3AED) : Colors.white.withValues(alpha: 0.25),
              width: 2,
            ),
          ),
          child: done
              ? const Icon(Icons.check, color: Colors.white, size: 13)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: done
                  ? Colors.white.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.90),
              fontSize: 14,
              fontWeight: FontWeight.w500,
              decoration: done ? TextDecoration.lineThrough : null,
              decorationColor: Colors.white.withValues(alpha: 0.30),
            ),
          ),
        ),
      ],
    )
        .animate(delay: Duration(milliseconds: delay))
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutCubic);
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final Color color;
  const _CategoryChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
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
