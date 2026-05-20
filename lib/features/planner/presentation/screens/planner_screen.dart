import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../todo/domain/entities/todo_entity.dart';
import '../../../todo/presentation/providers/todo_provider.dart';
import '../../../todo/presentation/widgets/todo_list_item.dart';

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.week;

  @override
  Widget build(BuildContext context) {
    final todosAsync = ref.watch(todosStreamProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Planner'),
        actions: [
          _ViewToggle(
            format: _calendarFormat,
            onChanged: (format) {
              setState(() => _calendarFormat = format);
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: todosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (todos) {
          final active = todos
              .where((t) => !t.isDeleted && !t.isArchived && t.dueDate != null)
              .toList();

          List<TodoEntity> tasksForDay(DateTime day) {
            return active
                .where((t) => DateFormatter.isSameDay(t.dueDate!, day))
                .toList();
          }

          final selectedTasks = tasksForDay(_selectedDay);

          return Column(
            children: [
              _CalendarCard(
                focusedDay: _focusedDay,
                selectedDay: _selectedDay,
                calendarFormat: _calendarFormat,
                eventLoader: tasksForDay,
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                onFormatChanged: (format) {
                  setState(() => _calendarFormat = format);
                },
                onPageChanged: (focusedDay) {
                  setState(() => _focusedDay = focusedDay);
                },
              ),
              _TaskListHeader(
                selectedDay: _selectedDay,
                taskCount: selectedTasks.length,
              ),
              Expanded(
                child: selectedTasks.isEmpty
                    ? const EmptyState(
                        icon: Icons.event_available_outlined,
                        title: 'No tasks scheduled',
                        message: 'Nothing is scheduled for this day.',
                      )
                    : _TaskList(
                        tasks: selectedTasks,
                        ref: ref,
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          // Pass selected date as ISO string extra so TaskEditorScreen can
          // pre-populate the due-date field when it supports extras.
          context.push('${AppRoutes.task}/new');
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Schedule task'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _ViewToggle extends StatelessWidget {
  final CalendarFormat format;
  final ValueChanged<CalendarFormat> onChanged;

  const _ViewToggle({required this.format, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<CalendarFormat>(
      style: SegmentedButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      segments: const [
        ButtonSegment(
          value: CalendarFormat.week,
          label: Text('Week'),
          icon: Icon(Icons.view_week_outlined, size: 16),
        ),
        ButtonSegment(
          value: CalendarFormat.month,
          label: Text('Month'),
          icon: Icon(Icons.calendar_month_outlined, size: 16),
        ),
      ],
      selected: {format},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) onChanged(selection.first);
      },
      showSelectedIcon: false,
    );
  }
}

class _CalendarCard extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime selectedDay;
  final CalendarFormat calendarFormat;
  final List<TodoEntity> Function(DateTime) eventLoader;
  final void Function(DateTime, DateTime) onDaySelected;
  final void Function(CalendarFormat) onFormatChanged;
  final void Function(DateTime) onPageChanged;

  const _CalendarCard({
    required this.focusedDay,
    required this.selectedDay,
    required this.calendarFormat,
    required this.eventLoader,
    required this.onDaySelected,
    required this.onFormatChanged,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: TableCalendar<TodoEntity>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2035, 12, 31),
        focusedDay: focusedDay,
        selectedDayPredicate: (day) =>
            DateFormatter.isSameDay(day, selectedDay),
        calendarFormat: calendarFormat,
        eventLoader: eventLoader,
        startingDayOfWeek: StartingDayOfWeek.monday,
        // Only allow the two formats controlled by the toggle
        availableCalendarFormats: const {
          CalendarFormat.week: 'Week',
          CalendarFormat.month: 'Month',
        },
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: context.text.titleMedium!.copyWith(
            fontWeight: FontWeight.w600,
          ),
          leftChevronIcon: Icon(
            Icons.chevron_left,
            color: context.colors.onSurface,
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right,
            color: context.colors.onSurface,
          ),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: context.text.bodySmall!.copyWith(
            color: context.colors.onSurface.withValues(alpha: 0.6),
            fontWeight: FontWeight.w600,
          ),
          weekendStyle: context.text.bodySmall!.copyWith(
            color: context.colors.error.withValues(alpha: 0.7),
            fontWeight: FontWeight.w600,
          ),
        ),
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: context.colors.primary.withValues(alpha: 0.25),
            shape: BoxShape.circle,
          ),
          todayTextStyle: context.text.bodyMedium!.copyWith(
            color: context.colors.primary,
            fontWeight: FontWeight.bold,
          ),
          selectedDecoration: BoxDecoration(
            color: context.colors.primary,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: context.text.bodyMedium!.copyWith(
            color: context.colors.onPrimary,
            fontWeight: FontWeight.bold,
          ),
          markerDecoration: BoxDecoration(
            color: context.colors.tertiary,
            shape: BoxShape.circle,
          ),
          markerSize: 5.0,
          markersMaxCount: 3,
          outsideDaysVisible: false,
          weekendTextStyle: context.text.bodyMedium!.copyWith(
            color: context.colors.error.withValues(alpha: 0.75),
          ),
        ),
        onDaySelected: onDaySelected,
        onFormatChanged: onFormatChanged,
        onPageChanged: onPageChanged,
      ),
    );
  }
}

class _TaskListHeader extends StatelessWidget {
  final DateTime selectedDay;
  final int taskCount;

  const _TaskListHeader({
    required this.selectedDay,
    required this.taskCount,
  });

  String _formatHeaderDate(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(day.year, day.month, day.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today, ${DateFormat('MMM d').format(day)}';
    if (diff == 1) return 'Tomorrow, ${DateFormat('MMM d').format(day)}';
    if (diff == -1) return 'Yesterday, ${DateFormat('MMM d').format(day)}';
    return DateFormat('EEEE, MMM d').format(day);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Text(
            _formatHeaderDate(selectedDay),
            style: context.text.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (taskCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: context.colors.primaryContainer,
                borderRadius: AppRadius.brPill,
              ),
              child: Text(
                '$taskCount task${taskCount == 1 ? '' : 's'}',
                style: context.text.labelSmall?.copyWith(
                  color: context.colors.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TaskList extends StatelessWidget {
  final List<TodoEntity> tasks;
  final WidgetRef ref;

  const _TaskList({required this.tasks, required this.ref});

  @override
  Widget build(BuildContext context) {
    final ctrl = ref.read(todoControllerProvider.notifier);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.huge * 1.5,
      ),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, i) {
        final task = tasks[i];
        return TodoListItem(
          todo: task,
          onTap: () => context.push('${AppRoutes.task}/${task.id}'),
          onToggle: () {
            HapticFeedback.lightImpact();
            ctrl.toggleComplete(task);
          },
          onDelete: () {
            ctrl.delete(task.id);
            context.showSnack('Moved to trash');
          },
          onPin: () => ctrl.togglePin(task),
          onArchive: () async {
            await ctrl.archive(task);
            if (context.mounted) context.showSnack('Archived');
          },
        );
      },
    );
  }
}
