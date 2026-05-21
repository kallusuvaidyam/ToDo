import 'dart:math' as math;
import 'dart:ui';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../ob_gradient_bg.dart';
import '../ob_progress_bar.dart';
import '../ob_cta_button.dart';

class OBTaskStep extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onFinish;
  const OBTaskStep({super.key, required this.onBack, required this.onFinish});

  @override
  State<OBTaskStep> createState() => _OBTaskStepState();
}

class _OBTaskStepState extends State<OBTaskStep> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late final ConfettiController _confetti;
  bool _celebrating = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 4));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.trim().isEmpty) {
      _focusNode.requestFocus();
      return;
    }
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _confetti.play();
    setState(() {
      _celebrating = true;
      _submitting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return OBGradientBg(
      child: Stack(
        children: [
          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                    CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                  ),
                  child: child,
                ),
              ),
              child: _celebrating
                  ? _CelebrationView(key: const ValueKey('celebrate'), onFinish: widget.onFinish)
                  : _InputView(
                      key: const ValueKey('input'),
                      controller: _controller,
                      focusNode: _focusNode,
                      submitting: _submitting,
                      onBack: widget.onBack,
                      onSubmit: _submit,
                    ),
            ),
          ),

          // Confetti burst from top-center
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.04,
              emissionFrequency: 0.08,
              numberOfParticles: 18,
              gravity: 0.12,
              shouldLoop: false,
              colors: const [
                Color(0xFF7C3AED),
                Color(0xFFA78BFA),
                Color(0xFFF59E0B),
                Color(0xFF10B981),
                Color(0xFFFBBF24),
                Color(0xFFEC4899),
              ],
              createParticlePath: _drawStar,
            ),
          ),
        ],
      ),
    );
  }
}

Path _drawStar(Size size) {
  final path = Path();
  final half = size.width / 2;
  final outerR = half;
  final innerR = half * 0.4;
  const points = 5;
  for (int i = 0; i < points * 2; i++) {
    final angle = (math.pi / points) * i - math.pi / 2;
    final r = i.isEven ? outerR : innerR;
    final x = half + r * math.cos(angle);
    final y = half + r * math.sin(angle);
    i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  path.close();
  return path;
}

// ─── Input view ──────────────────────────────────────────────────────────────

class _InputView extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool submitting;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  const _InputView({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.submitting,
    required this.onBack,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const OBProgressBar(step: 5, totalSteps: 5),
          const SizedBox(height: 28),

          GestureDetector(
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
          ),

          const SizedBox(height: 24),

          const Text(
            'Create your\nfirst task.',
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
              .slideX(begin: -0.08, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 8),

          Text(
            'What\'s the one thing you want to get done today?',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.52), fontSize: 15),
          ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

          const SizedBox(height: 32),

          // Premium text field
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                  color: Colors.white.withValues(alpha: 0.07),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 3,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Finish the project proposal…',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.30),
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                  ),
                  cursorColor: const Color(0xFFA78BFA),
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ),
          )
              .animate(delay: 200.ms)
              .fadeIn(duration: 500.ms)
              .slideY(begin: 0.15, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 12),

          Text(
            '✨  Type anything — we\'ll help you organize it.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 13,
            ),
          ).animate(delay: 350.ms).fadeIn(duration: 400.ms),

          const SizedBox(height: 32),

          OBCtaButton(
            label: 'Create & Begin Journey',
            icon: Icons.rocket_launch_rounded,
            gradientColors: const [Color(0xFF059669), Color(0xFF047857)],
            loading: submitting,
            onPressed: submitting ? null : onSubmit,
          ).animate(delay: 450.ms).fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0, duration: 400.ms),

          const SizedBox(height: 12),

          Center(
            child: TextButton(
              onPressed: onSubmit,
              child: Text(
                'Skip for now',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 14,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─── Celebration view ─────────────────────────────────────────────────────────

class _CelebrationView extends StatelessWidget {
  final VoidCallback onFinish;
  const _CelebrationView({super.key, required this.onFinish});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Big animated check
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF10B981), Color(0xFF059669)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF10B981).withValues(alpha: 0.55),
                  blurRadius: 48,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 58),
          )
              .animate()
              .scale(
                begin: const Offset(0.2, 0.2),
                end: const Offset(1.0, 1.0),
                duration: 700.ms,
                curve: Curves.elasticOut,
              )
              .fadeIn(duration: 300.ms),

          const SizedBox(height: 40),

          const Text(
            'Your journey\nbegins now! 🎉',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              height: 1.18,
              letterSpacing: -0.8,
            ),
          )
              .animate(delay: 300.ms)
              .fadeIn(duration: 600.ms)
              .slideY(begin: 0.2, end: 0, duration: 600.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 16),

          Text(
            'First task created. Your 7-day streak\nstarts today. Let\'s make it happen.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 16,
              height: 1.55,
            ),
          )
              .animate(delay: 500.ms)
              .fadeIn(duration: 500.ms),

          const SizedBox(height: 16),

          // Streak chips
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _CelebChip(emoji: '🔥', label: 'Streak started'),
              SizedBox(width: 10),
              _CelebChip(emoji: '✅', label: '1 task created'),
            ],
          )
              .animate(delay: 700.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.15, end: 0, duration: 400.ms),

          const SizedBox(height: 56),

          OBCtaButton(
            label: 'Let\'s go →',
            icon: null,
            onPressed: onFinish,
          )
              .animate(delay: 900.ms)
              .fadeIn(duration: 500.ms)
              .slideY(begin: 0.3, end: 0, duration: 500.ms, curve: Curves.easeOutCubic),
        ],
      ),
    );
  }
}

class _CelebChip extends StatelessWidget {
  final String emoji;
  final String label;
  const _CelebChip({required this.emoji, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
