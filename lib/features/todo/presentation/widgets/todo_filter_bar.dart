import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../providers/todo_provider.dart';

class TodoFilterBar extends ConsumerWidget {
  const TodoFilterBar({super.key});

  static const _items = [
    (TodoFilter.all, 'All', Icons.list_alt_rounded),
    (TodoFilter.today, 'Today', Icons.today_rounded),
    (TodoFilter.upcoming, 'Upcoming', Icons.event_outlined),
    (TodoFilter.overdue, 'Overdue', Icons.warning_amber_rounded),
    (TodoFilter.completed, 'Completed', Icons.check_circle_outline),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(todoFilterProvider);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: _items.length,
        separatorBuilder: (_, __) => AppSpacing.hSm,
        itemBuilder: (_, i) {
          final (filter, label, icon) = _items[i];
          final selected = current == filter;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: AppRadius.brPill,
              onTap: () => ref.read(todoFilterProvider.notifier).state = filter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? context.colors.primary
                      : context.colors.surfaceContainerHighest,
                  borderRadius: AppRadius.brPill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: selected
                          ? context.colors.onPrimary
                          : context.colors.onSurface.withValues(alpha: 0.7),
                    ),
                    AppSpacing.hXs,
                    Text(
                      label,
                      style: TextStyle(
                        color: selected
                            ? context.colors.onPrimary
                            : context.colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
