import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/achievements/domain/entities/user_level.dart';
import '../extensions/context_extensions.dart';

class UserAvatar extends StatelessWidget {
  final String initials;
  final String? photoUrl;
  final double radius;
  final double? fontSize;
  /// When set, draws an animated gradient ring matching the level frame tier.
  final FrameTier? frameTier;

  const UserAvatar({
    super.key,
    required this.initials,
    this.photoUrl,
    required this.radius,
    this.fontSize,
    this.frameTier,
  });

  @override
  Widget build(BuildContext context) {
    final imageProvider = _imageProvider(photoUrl);
    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: context.colors.primary.withValues(alpha: 0.15),
      backgroundImage: imageProvider,
      child: imageProvider == null
          ? Text(
              initials,
              style: TextStyle(
                color: context.colors.primary,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );

    Widget content;
    if (imageProvider == null) {
      content = avatar;
    } else {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _showPreview(context, imageProvider),
          child: avatar,
        ),
      );
    }

    final tier = frameTier;
    if (tier == null || tier == FrameTier.none) return content;

    return _FramedAvatar(
      tier: tier,
      radius: radius,
      child: content,
    );
  }

  ImageProvider<Object>? _imageProvider(String? photoUrl) {
    if (photoUrl == null || photoUrl.trim().isEmpty) return null;

    if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
      return NetworkImage(photoUrl);
    }

    final file = File(photoUrl);
    if (!file.existsSync()) return null;
    return FileImage(file);
  }

  void _showPreview(BuildContext context, ImageProvider<Object> imageProvider) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.86),
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image(
                  image: imageProvider,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 24,
              right: 24,
              child: IconButton.filled(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Animated gradient frame ring
// ---------------------------------------------------------------------------

class _FramedAvatar extends StatefulWidget {
  final FrameTier tier;
  final double radius;
  final Widget child;

  const _FramedAvatar({
    required this.tier,
    required this.radius,
    required this.child,
  });

  @override
  State<_FramedAvatar> createState() => _FramedAvatarState();
}

class _FramedAvatarState extends State<_FramedAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.tier.gradientColors;
    final borderWidth = widget.tier == FrameTier.diamond ? 3.5 : 3.0;
    final size = (widget.radius + borderWidth + 2) * 2;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        return CustomPaint(
          painter: _GradientRingPainter(
            colors: colors,
            rotation: _ctrl.value * 2 * math.pi,
            strokeWidth: borderWidth,
          ),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _GradientRingPainter extends CustomPainter {
  final List<Color> colors;
  final double rotation;
  final double strokeWidth;

  const _GradientRingPainter({
    required this.colors,
    required this.rotation,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = SweepGradient(
      colors: colors,
      startAngle: rotation,
      endAngle: rotation + 2 * math.pi,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = gradient.createShader(rect);

    canvas.drawCircle(rect.center, (size.width / 2) - strokeWidth / 2, paint);
  }

  @override
  bool shouldRepaint(_GradientRingPainter old) =>
      old.rotation != rotation || old.colors != colors;
}
