import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/achievements/presentation/providers/achievement_provider.dart';

/// A compact badge that displays the user's current completion streak.
///
/// Use [large] = false (default) for the AppBar and [large] = true for
/// a stats/profile page where more visual weight is appropriate.
///
/// Accessibility: the outer [Semantics] node announces "{count} day streak"
/// to screen readers; inner children are excluded from the semantic tree to
/// avoid double-reading the flame emoji and number separately.
class StreakBadge extends ConsumerWidget {
  /// When false (default) renders a compact pill suitable for an AppBar.
  /// When true renders a larger version for stats/profile pages.
  final bool large;

  const StreakBadge({super.key, this.large = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(currentStreakProvider);

    final bool active = streak > 0;

    final Color textColor = active ? Colors.white : Colors.grey.shade600;

    final double fontSize = large ? 16.0 : 13.0;
    final double emojiSize = large ? 22.0 : 16.0;
    final EdgeInsets padding = large
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 10, vertical: 4);

    return Semantics(
      label: '$streak day streak',
      // Exclude children so screen readers don't also read '🔥' + number.
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: padding,
          decoration: BoxDecoration(
            color: active
                ? Colors.amber.shade700
                : Colors.grey.shade200,
            gradient: active
                ? LinearGradient(
                    colors: [
                      Colors.amber.shade700,
                      Colors.orange.shade600,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            borderRadius: BorderRadius.circular(999),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '🔥',
                style: TextStyle(fontSize: emojiSize),
              ),
              const SizedBox(width: 4),
              Text(
                '$streak',
                style: TextStyle(
                  fontSize: fontSize,
                  color: active ? textColor : Colors.grey.shade500,
                  fontWeight:
                      active ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
