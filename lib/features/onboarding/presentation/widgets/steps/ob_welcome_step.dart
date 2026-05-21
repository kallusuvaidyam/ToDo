import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../ob_gradient_bg.dart';
import '../ob_cta_button.dart';

class OBWelcomeStep extends StatelessWidget {
  final VoidCallback onNext;
  const OBWelcomeStep({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return OBGradientBg(
      child: SafeArea(
        // LayoutBuilder + SingleChildScrollView + ConstrainedBox + IntrinsicHeight
        // lets Spacer work correctly while preventing overflow on compact screens.
        child: LayoutBuilder(
          builder: (_, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      const Spacer(flex: 2),

                      // App icon
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF9F67FF), Color(0xFF6D28D9)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C3AED).withValues(alpha: 0.65),
                              blurRadius: 48,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                          size: 50,
                        ),
                      )
                          .animate()
                          .scale(
                            begin: const Offset(0.4, 0.4),
                            end: const Offset(1.0, 1.0),
                            duration: 800.ms,
                            curve: Curves.elasticOut,
                          )
                          .fadeIn(duration: 400.ms),

                      const SizedBox(height: 28), // was 44 — saves 16dp

                      // Headline
                      const Text(
                        'Organize your\nlife beautifully.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -1.0,
                        ),
                      )
                          .animate(delay: 300.ms)
                          .fadeIn(duration: 600.ms)
                          .slideY(
                            begin: 0.25,
                            end: 0,
                            duration: 600.ms,
                            curve: Curves.easeOutCubic,
                          ),

                      const SizedBox(height: 14), // was 16 — saves 2dp

                      // Subtitle
                      Text(
                        'The only productivity app\nyou\'ll ever need.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                          height: 1.55,
                        ),
                      )
                          .animate(delay: 480.ms)
                          .fadeIn(duration: 600.ms)
                          .slideY(
                            begin: 0.2,
                            end: 0,
                            duration: 600.ms,
                            curve: Curves.easeOutCubic,
                          ),

                      const Spacer(flex: 3),

                      // CTA
                      OBCtaButton(
                        label: 'Begin Your Journey',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: onNext,
                      )
                          .animate(delay: 700.ms)
                          .fadeIn(duration: 500.ms)
                          .slideY(
                            begin: 0.4,
                            end: 0,
                            duration: 500.ms,
                            curve: Curves.easeOutCubic,
                          ),

                      const SizedBox(height: 14), // was 20 — saves 6dp

                      // Social proof chips
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _StatChip(emoji: '⭐', value: '4.9', label: 'Rating'),
                          SizedBox(width: 28),
                          _StatChip(emoji: '👥', value: '50K+', label: 'Users'),
                          SizedBox(width: 28),
                          _StatChip(emoji: '✅', value: '1M+', label: 'Tasks done'),
                        ],
                      )
                          .animate(delay: 900.ms)
                          .fadeIn(duration: 500.ms),

                      const SizedBox(height: 20), // was 36 — saves 16dp
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  const _StatChip({
    required this.emoji,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.42),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
