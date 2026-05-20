import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../todo/domain/entities/todo_entity.dart';
import '../../../todo/presentation/providers/todo_provider.dart';
import '../../../todo/presentation/widgets/todo_list_item.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  Widget build(BuildContext context) {
    final todosAsync = ref.watch(todosStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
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

          final selected = tasksForDay(_selectedDay);

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(AppSpacing.md),
                child: TableCalendar<TodoEntity>(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2035, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) =>
                      DateFormatter.isSameDay(day, _selectedDay),
                  calendarFormat: _calendarFormat,
                  eventLoader: tasksForDay,
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  availableCalendarFormats: const {
                    CalendarFormat.month: 'Month',
                    CalendarFormat.twoWeeks: '2 weeks',
                    CalendarFormat.week: 'Week',
                  },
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
                    _focusedDay = focusedDay;
                  },
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: context.colors.primary.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: BoxDecoration(
                      color: context.colors.primary,
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: BoxDecoration(
                      color: context.colors.tertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Text(
                      DateFormatter.displayDate(_selectedDay),
                      style: context.text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${selected.length} task${selected.length == 1 ? '' : 's'}',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: selected.isEmpty
                    ? const EmptyState(
                        icon: Icons.event_available_outlined,
                        title: 'No tasks',
                        message: 'Nothing scheduled for this day.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        itemCount: selected.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, i) {
                          final task = selected[i];
                          final ctrl = ref.read(todoControllerProvider.notifier);
                          return TodoListItem(
                            todo: task,
                            onTap: () => context.push(
                              '${AppRoutes.task}/${task.id}',
                            ),
                            onToggle: () => ctrl.toggleComplete(task),
                            onDelete: () => ctrl.delete(task.id),
                            onPin: () => ctrl.togglePin(task),
                            onArchive: () => ctrl.archive(task),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
