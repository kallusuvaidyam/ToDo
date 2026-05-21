import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class OBGradientBg extends StatelessWidget {
  final Widget child;
  const OBGradientBg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D0B1E), Color(0xFF1A0A3E), Color(0xFF0A0A1A)],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -100,
          left: -70,
          child: _GlowOrb(
            size: 300,
            color: const Color(0xFF7C3AED).withValues(alpha: 0.30),
            duration: 5500,
            delayMs: 0,
          ),
        ),
        Positioned(
          bottom: -80,
          right: -90,
          child: _GlowOrb(
            size: 340,
            color: const Color(0xFF4F46E5).withValues(alpha: 0.25),
            duration: 6500,
            delayMs: 800,
          ),
        ),
        Positioned(
          top: 200,
          right: 10,
          child: _GlowOrb(
            size: 130,
            color: const Color(0xFFA78BFA).withValues(alpha: 0.22),
            duration: 4200,
            delayMs: 400,
          ),
        ),
        Positioned(
          top: 380,
          left: -40,
          child: _GlowOrb(
            size: 170,
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.18),
            duration: 7000,
            delayMs: 1200,
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  final int duration;
  final int delayMs;

  const _GlowOrb({
    required this.size,
    required this.color,
    required this.duration,
    required this.delayMs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    )
        .animate(
          onPlay: (c) => c.repeat(reverse: true),
          delay: Duration(milliseconds: delayMs),
        )
        .scale(
          begin: const Offset(0.82, 0.82),
          end: const Offset(1.18, 1.18),
          duration: Duration(milliseconds: duration),
          curve: Curves.easeInOut,
        );
  }
}
