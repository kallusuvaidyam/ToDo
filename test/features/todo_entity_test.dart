import 'package:flutter_test/flutter_test.dart';
import 'package:premium_todo_app/features/todo/domain/entities/task_priority.dart';
import 'package:premium_todo_app/features/todo/domain/entities/todo_entity.dart';

void main() {
  TodoEntity sample({
    String id = 't1',
    String title = 'Task',
    bool isCompleted = false,
    DateTime? dueDate,
    List<SubtaskEntity> subtasks = const [],
  }) {
    final now = DateTime(2026, 5, 19);
    return TodoEntity(
      id: id,
      title: title,
      notes: '',
      isCompleted: isCompleted,
      dueDate: dueDate,
      reminderTime: null,
      priority: TaskPriority.medium,
      categoryId: null,
      tags: const [],
      subtasks: subtasks,
      recurrence: RecurrenceType.none,
      isPinned: false,
      isArchived: false,
      isDeleted: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
      completedAt: null,
    );
  }

  group('TodoEntity', () {
    test('isOverdue is false for completed tasks', () {
      final past = DateTime.now().subtract(const Duration(days: 2));
      final task = sample(isCompleted: true, dueDate: past);
      expect(task.isOverdue, isFalse);
    });

    test('isOverdue is true for incomplete tasks with past due date', () {
      final past = DateTime.now().subtract(const Duration(days: 2));
      final task = sample(dueDate: past);
      expect(task.isOverdue, isTrue);
    });

    test('subtaskProgress is 0 when no subtasks', () {
      final task = sample();
      expect(task.subtaskProgress, 0.0);
      expect(task.hasSubtasks, isFalse);
    });

    test('subtaskProgress reflects completed subtasks', () {
      final subs = [
        SubtaskEntity(id: 's1', title: 'a', isCompleted: true),
        SubtaskEntity(id: 's2', title: 'b', isCompleted: false),
        SubtaskEntity(id: 's3', title: 'c', isCompleted: true),
      ];
      final task = sample(subtasks: subs);
      expect(task.hasSubtasks, isTrue);
      expect(task.subtaskProgress, closeTo(2 / 3, 1e-9));
    });

    test('copyWith clears due date when flag is set', () {
      final task = sample(dueDate: DateTime(2026, 6, 1));
      final cleared = task.copyWith(clearDueDate: true);
      expect(cleared.dueDate, isNull);
    });
  });
}
