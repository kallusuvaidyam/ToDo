import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/todo_entity.dart';

final _minuteTickProvider = StreamProvider<void>(
  (ref) => Stream.periodic(const Duration(minutes: 1)),
);

class TodoListItem extends StatelessWidget {
  final TodoEntity todo;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onPin;
  final VoidCallback onArchive;
  final bool isSelected;
  // Optional left-border tint from the task's category colour.
  final Color? categoryColor;

  const TodoListItem({
    super.key,
    required this.todo,
    required this.onTap,
    this.onLongPress,
    required this.onToggle,
    required this.onDelete,
    required this.onPin,
    required this.onArchive,
    this.isSelected = false,
    this.categoryColor,
  });

  /// Builds the composite semantic label for the whole list item so that
  /// screen readers surface title, priority, due date, overdue status and
  /// completion state in a single focused announcement.
  String _itemSemanticLabel() {
    final buffer = StringBuffer(todo.title);
    if (todo.priority != TaskPriority.none) {
      buffer.write(', ${todo.priority.label} priority');
    }
    if (todo.dueDate != null) {
      buffer.write(', due ${DateFormatter.displayDate(todo.dueDate!)}');
    }
    if (todo.isOverdue) buffer.write(', overdue');
    if (todo.isCompleted) buffer.write(', completed');
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[dueDate] title="${todo.title}" → ${todo.dueDate}');
    return Slidable(
      key: ValueKey(todo.id),
      startActionPane: ActionPane(
        motion: const ScrollMotion(),
        extentRatio: 0.6,
        children: _buildActions(context),
      ),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        extentRatio: 0.6,
        children: _buildActions(context),
      ),
      // Wrap the tappable card in Semantics so screen readers announce full
      // task context with a helpful hint about available interactions.
      child: Semantics(
        label: _itemSemanticLabel(),
        hint: 'Double tap to open, swipe for more actions',
        button: false,
        checked: todo.isCompleted,
        onTap: onTap,
        // Exclude inner widgets from the semantic tree; they have their own
        // focused Semantics nodes where needed (checkbox, tags).
        child: ExcludeSemantics(
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: AppRadius.brLg,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.colors.primaryContainer.withValues(alpha: 0.45)
                    : context.colors.surface,
                borderRadius: AppRadius.brLg,
                border: Border.all(
                  color: isSelected
                      ? context.colors.primary.withValues(alpha: 0.55)
                      : (categoryColor?.withValues(alpha: 0.5) ??
                          context.colors.outline.withValues(alpha: 0.4)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Re-expose the checkbox with its own semantic label so
                  // users navigating by element can toggle completion directly.
                  Semantics(
                    label: todo.isCompleted
                        ? 'Mark ${todo.title} as incomplete'
                        : 'Mark ${todo.title} as complete',
                    button: true,
                    onTap: onToggle,
                    child: ExcludeSemantics(
                      child: _CheckCircle(
                        isCompleted: todo.isCompleted,
                        color: todo.priority.color,
                        onTap: onToggle,
                      ),
                    ),
                  ),
                  AppSpacing.hMd,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                todo.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium?.copyWith(
                                  decoration: todo.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: todo.isCompleted
                                      ? context.colors.onSurface
                                          .withValues(alpha: 0.45)
                                      : context.colors.onSurface,
                                ),
                              ),
                            ),
                            if (todo.isPinned)
                              Icon(
                                Icons.push_pin,
                                size: 16,
                                color: context.colors.primary,
                              ),
                          ],
                        ),
                        if (todo.notes != null && todo.notes!.isNotEmpty) ...[
                          AppSpacing.vXs,
                          Text(
                            todo.notes!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.onSurface
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                        if (todo.hasSubtasks) ...[
                          AppSpacing.vSm,
                          _SubtaskProgress(
                            progress: todo.subtaskProgress,
                          ),
                        ],
                        AppSpacing.vSm,
                        Row(
                          children: [
                            // ── Priority badge (always shown, "None" when unset)
                            _PriorityBadge(priority: todo.priority),
                            AppSpacing.hXs,
                            if (todo.dueDate != null) ...[
                              Icon(
                                Icons.event_outlined,
                                size: 14,
                                color: todo.isOverdue
                                    ? context.colors.error
                                    : context.colors.onSurface
                                        .withValues(alpha: 0.6),
                              ),
                              AppSpacing.hXs,
                              Text(
                                DateFormatter.displayDate(todo.dueDate!),
                                style: context.text.bodySmall?.copyWith(
                                  color: todo.isOverdue
                                      ? context.colors.error
                                      : context.colors.onSurface
                                          .withValues(alpha: 0.65),
                                  fontWeight: todo.isOverdue
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              AppSpacing.hMd,
                            ],
                            if (todo.reminderTime != null) ...[
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 14,
                                color: context.colors.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                              AppSpacing.hXs,
                            ],
                            if (todo.tags.isNotEmpty)
                              Expanded(
                                child: Semantics(
                                  label: 'Tags: ${todo.tags.join(', ')}',
                                  child: ExcludeSemantics(
                                    child: Text(
                                      todo.tags.map((t) => '#$t').join(' '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.bodySmall?.copyWith(
                                        color: context.colors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (todo.dueDate != null && !todo.isCompleted)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: _CountdownBadge(dueDate: todo.dueDate!),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    return [
      SlidableAction(
        onPressed: (_) => onPin(),
        backgroundColor: context.colors.secondary,
        foregroundColor: context.colors.onSecondary,
        icon: todo.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
        label: todo.isPinned ? 'Unpin' : 'Pin',
      ),
      SlidableAction(
        onPressed: (_) => onArchive(),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        icon: Icons.archive_outlined,
        label: 'Archive',
      ),
      SlidableAction(
        onPressed: (_) => onDelete(),
        backgroundColor: context.colors.error,
        foregroundColor: context.colors.onError,
        icon: Icons.delete_outline_rounded,
        label: 'Delete',
      ),
    ];
  }
}

class _CheckCircle extends StatelessWidget {
  final bool isCompleted;
  final Color color;
  final VoidCallback onTap;

  const _CheckCircle({
    required this.isCompleted,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 24,
        height: 24,
        margin: const EdgeInsets.only(top: 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isCompleted ? color : Colors.transparent,
          border: Border.all(
            color: isCompleted ? color : color.withValues(alpha: 0.6),
            width: 2,
          ),
        ),
        child: isCompleted
            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
            : null,
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final TaskPriority priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    final isNone = priority == TaskPriority.none;
    final color = isNone
        ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35)
        : priority.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.brPill,
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(priority.icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            priority.label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: isNone ? FontWeight.w400 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtaskProgress extends StatelessWidget {
  final double progress;
  const _SubtaskProgress({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadius.brPill,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: context.colors.primary.withValues(alpha: 0.15),
            ),
          ),
        ),
        AppSpacing.hSm,
        Text(
          '${(progress * 100).toInt()}%',
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _CountdownBadge extends ConsumerWidget {
  final DateTime dueDate;
  const _CountdownBadge({required this.dueDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(_minuteTickProvider);
    final remaining = dueDate.difference(DateTime.now());
    if (remaining.isNegative) return const SizedBox.shrink();

    final String label;
    if (remaining.inDays >= 1) {
      label = '${remaining.inDays}d ${remaining.inHours % 24}h';
    } else if (remaining.inHours >= 1) {
      label = '${remaining.inHours}h ${remaining.inMinutes % 60}m';
    } else if (remaining.inMinutes >= 1) {
      label = '${remaining.inMinutes}m';
    } else {
      label = '<1m';
    }

    return Text(
      label,
      style: context.text.labelSmall?.copyWith(
        color: context.colors.onSurface.withValues(alpha: 0.5),
      ),
    );
  }
}
