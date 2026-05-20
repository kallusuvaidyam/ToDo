import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../providers/focus_provider.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FocusState focus =
        ref.watch<FocusState>(focusStateProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: AppSpacing.lg,
        title: Text(
          'Focus',
          style: context.text.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Link a task',
            icon: Icon(
              focus.linkedTodoId != null
                  ? Icons.link_rounded
                  : Icons.link_off_rounded,
              color: focus.linkedTodoId != null
                  ? context.colors.primary
                  : context.colors.onSurface.withValues(alpha: 0.45),
            ),
            onPressed: () => _showTaskSelector(context, ref),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Linked task chip ─────────────────────────────────────────
              if (focus.linkedTodoId != null) ...[
                _LinkedTaskChip(todoId: focus.linkedTodoId!),
                AppSpacing.vLg,
              ],

              AppSpacing.vMd,

              // ── Phase label ──────────────────────────────────────────────
              _PhaseLabel(phase: focus.phase),
              AppSpacing.vXl,

              // ── Circular Timer ───────────────────────────────────────────
              _TimerCircle(focus: focus),
              AppSpacing.vMd,

              // ── Motivational subtitle ────────────────────────────────────
              Text(
                focus.phase.motivationalLabel,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurface.withValues(alpha: 0.55),
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
              AppSpacing.vXl,

              // ── Session dots ─────────────────────────────────────────────
              _SessionDots(completedInSet: focus.sessionsCompletedInSet),
              AppSpacing.vXxl,

              // ── Control buttons ──────────────────────────────────────────
              _ControlButtons(focus: focus),
              AppSpacing.vXxl,

              // ── Stats row ────────────────────────────────────────────────
              _StatsRow(focus: focus),

              const SizedBox(height: AppSpacing.huge),
            ],
          ),
        ),
      ),
    );
  }

  void _showTaskSelector(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (_) => const _TaskSelectorSheet(),
    );
  }
}

// ---------------------------------------------------------------------------
// Phase label
// ---------------------------------------------------------------------------

class _PhaseLabel extends StatelessWidget {
  final FocusPhase phase;

  const _PhaseLabel({required this.phase});

  Color _phaseColor(BuildContext context) {
    switch (phase) {
      case FocusPhase.idle:
      case FocusPhase.work:
        return Theme.of(context).colorScheme.primary;
      case FocusPhase.shortBreak:
        return Colors.green.shade500;
      case FocusPhase.longBreak:
        return Colors.teal.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _phaseColor(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey<FocusPhase>(phase),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: AppRadius.brPill,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Text(
          phase.label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 0.5,
              ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Circular timer
// ---------------------------------------------------------------------------

class _TimerCircle extends StatelessWidget {
  final FocusState focus;

  const _TimerCircle({required this.focus});

  Color _phaseColor(BuildContext context) {
    switch (focus.phase) {
      case FocusPhase.idle:
      case FocusPhase.work:
        return Theme.of(context).colorScheme.primary;
      case FocusPhase.shortBreak:
        return Colors.green.shade500;
      case FocusPhase.longBreak:
        return Colors.teal.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _phaseColor(context);
    final double size =
        math.min(context.screenSize.width - AppSpacing.xl * 4, 280.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _ArcPainter(
              progress: focus.progressFraction,
              color: color,
              trackColor: color.withValues(alpha: 0.12),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  transitionBuilder: (child, anim) =>
                      FadeTransition(opacity: anim, child: child),
                  child: Text(
                    focus.formattedTime,
                    key: ValueKey<String>(focus.formattedTime),
                    style: Theme.of(context)
                        .textTheme
                        .displayMedium
                        ?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                if (focus.isRunning)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Icon(
                      Icons.timer_rounded,
                      size: AppIconSize.md,
                      color: color.withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _ArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 10;
    const strokeWidth = 12.0;

    // Track ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    if (progress <= 0) return;

    // Progress arc — starts at top (-π/2), sweeps clockwise
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor;
}

// ---------------------------------------------------------------------------
// Session dots
// ---------------------------------------------------------------------------

class _SessionDots extends StatelessWidget {
  final int completedInSet; // 0–3

  const _SessionDots({required this.completedInSet});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(4, (i) {
        final bool done = i < completedInSet;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: done ? 12 : 10,
            height: done ? 12 : 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? context.colors.primary
                  : context.colors.outline.withValues(alpha: 0.4),
              border: done
                  ? null
                  : Border.all(
                      color: context.colors.outline.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
            ),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Control buttons
// ---------------------------------------------------------------------------

class _ControlButtons extends ConsumerWidget {
  final FocusState focus;

  const _ControlButtons({required this.focus});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FocusNotifier notifier =
        ref.read<FocusNotifier>(focusStateProvider.notifier);

    if (focus.isIdle) {
      return FilledButton.icon(
        onPressed: notifier.start,
        icon: const Icon(Icons.play_arrow_rounded, size: 22),
        label: const Text('Start Focus'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(200, 52),
          textStyle: context.text.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (focus.isRunning) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundIconButton(
            icon: Icons.pause_rounded,
            label: 'Pause',
            onTap: notifier.pause,
            color: context.colors.primary,
          ),
          AppSpacing.hXl,
          _RoundIconButton(
            icon: Icons.skip_next_rounded,
            label: 'Skip',
            onTap: notifier.skip,
            color: context.colors.onSurface.withValues(alpha: 0.55),
            outlined: true,
          ),
        ],
      );
    }

    // Paused
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundIconButton(
          icon: Icons.play_arrow_rounded,
          label: 'Resume',
          onTap: notifier.resume,
          color: context.colors.primary,
        ),
        AppSpacing.hXl,
        _RoundIconButton(
          icon: Icons.stop_rounded,
          label: 'Reset',
          onTap: notifier.reset,
          color: context.colors.error,
          outlined: true,
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool outlined;

  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: outlined ? Colors.transparent : color,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 64,
              height: 64,
              decoration: outlined
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 2),
                    )
                  : null,
              child: Icon(
                icon,
                size: 28,
                color: outlined ? color : Colors.white,
              ),
            ),
          ),
        ),
        AppSpacing.vXs,
        Text(
          label,
          style: context.text.labelSmall?.copyWith(
            color: context.colors.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Stats row
// ---------------------------------------------------------------------------

class _StatsRow extends StatelessWidget {
  final FocusState focus;

  const _StatsRow({required this.focus});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StatPill(
          label: 'Today',
          value: '${focus.todaySessionCount} sessions',
          icon: Icons.repeat_rounded,
        ),
        AppSpacing.hXl,
        _StatPill(
          label: 'Total',
          value: '${focus.todayFocusMinutes} min',
          icon: Icons.timer_outlined,
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatPill({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: AppRadius.brPill,
        border: Border.all(
          color: context.colors.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: context.colors.primary),
          AppSpacing.hXs,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: context.text.labelSmall?.copyWith(
                  color: context.colors.onSurface.withValues(alpha: 0.5),
                ),
              ),
              Text(
                value,
                style: context.text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Linked task chip
// ---------------------------------------------------------------------------

class _LinkedTaskChip extends ConsumerWidget {
  final String todoId;

  const _LinkedTaskChip({required this.todoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () =>
          ref.read<FocusNotifier>(focusStateProvider.notifier).linkTodo(null),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: context.colors.primaryContainer.withValues(alpha: 0.5),
          borderRadius: AppRadius.brPill,
          border: Border.all(
            color: context.colors.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.link_rounded, size: 15, color: context.colors.primary),
            AppSpacing.hXs,
            Text(
              'Task linked',
              style: context.text.labelMedium?.copyWith(
                color: context.colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            AppSpacing.hXs,
            Icon(
              Icons.close_rounded,
              size: 14,
              color: context.colors.primary.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Task selector bottom sheet
// ---------------------------------------------------------------------------

class _TaskSelectorSheet extends ConsumerWidget {
  const _TaskSelectorSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Link a Task',
            style: context.text.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          AppSpacing.vMd,
          Text(
            'Task linking will be available once you have active tasks. '
            'Create a task from the home screen first.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurface.withValues(alpha: 0.65),
            ),
          ),
          AppSpacing.vXl,
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
