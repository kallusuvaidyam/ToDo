import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/alarm_service.dart';
import '../../data/datasources/todo_local_datasource.dart';
import '../../data/models/todo_model.dart';
import '../../data/repositories/todo_repository_impl.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/repositories/todo_repository.dart';

/// Hive box must be opened in main() and injected via overrideWithValue.
final todoBoxProvider = Provider<Box<TodoModel>>((ref) {
  throw UnimplementedError('todoBoxProvider must be overridden in main()');
});

final todoLocalDataSourceProvider = Provider<TodoLocalDataSource>(
  (ref) => TodoLocalDataSourceImpl(ref.watch(todoBoxProvider)),
);

final todoRepositoryProvider = Provider<TodoRepository>(
  (ref) => TodoRepositoryImpl(ref.watch(todoLocalDataSourceProvider)),
);

/// Live stream of all todos, including archived and deleted items.
final allTodosStreamProvider = StreamProvider<List<TodoEntity>>((ref) async* {
  final local = ref.watch(todoLocalDataSourceProvider);

  List<TodoEntity> readAll() {
    final list = local.getAll().map((m) => m.toEntity()).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  yield readAll();
  await for (final _ in local.watch()) {
    yield readAll();
  }
});

/// Live stream of all visible (non-deleted, non-archived) todos.
final todosStreamProvider = StreamProvider<List<TodoEntity>>(
  (ref) => ref.watch(todoRepositoryProvider).watchTodos(),
);

/// Filter options
enum TodoFilter { all, today, upcoming, completed, overdue }

final todoFilterProvider = StateProvider<TodoFilter>((ref) => TodoFilter.all);

final searchQueryProvider = StateProvider<String>((ref) => '');

final filteredTodosProvider = Provider<AsyncValue<List<TodoEntity>>>((ref) {
  final todos = ref.watch(todosStreamProvider);
  final filter = ref.watch(todoFilterProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();

  return todos.whenData((list) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    Iterable<TodoEntity> result = list;

    switch (filter) {
      case TodoFilter.all:
        result = result.where((t) => !t.isCompleted);
      case TodoFilter.today:
        result = result.where((t) {
          if (t.dueDate == null) return false;
          final d = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
          return d == today && !t.isCompleted;
        });
      case TodoFilter.upcoming:
        result = result.where((t) {
          if (t.dueDate == null) return false;
          return t.dueDate!.isAfter(today.add(const Duration(days: 1))) &&
              !t.isCompleted;
        });
      case TodoFilter.completed:
        result = result.where((t) => t.isCompleted);
      case TodoFilter.overdue:
        result = result.where((t) => t.isOverdue);
    }

    if (query.isNotEmpty) {
      result = result.where((t) {
        return t.title.toLowerCase().contains(query) ||
            (t.notes?.toLowerCase().contains(query) ?? false) ||
            t.tags.any((tag) => tag.toLowerCase().contains(query));
      });
    }

    return result.toList();
  });
});

/// Stats — quick counts for dashboard / empty states.
final todoStatsProvider = Provider<TodoStats>((ref) {
  final todos = ref.watch(todosStreamProvider).valueOrNull ?? const [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  var pending = 0;
  var completed = 0;
  var overdue = 0;
  var todayCount = 0;
  for (final t in todos) {
    if (t.isCompleted) {
      completed++;
    } else {
      pending++;
    }
    if (t.isOverdue) overdue++;
    if (t.dueDate != null) {
      final d = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      if (d == today) todayCount++;
    }
  }
  return TodoStats(
    pending: pending,
    completed: completed,
    overdue: overdue,
    today: todayCount,
  );
});

class TodoStats {
  final int pending;
  final int completed;
  final int overdue;
  final int today;
  const TodoStats({
    required this.pending,
    required this.completed,
    required this.overdue,
    required this.today,
  });
}

/// Notifier for create / update / delete actions.
final todoControllerProvider =
    AsyncNotifierProvider<TodoController, void>(TodoController.new);

class TodoController extends AsyncNotifier<void> {
  static const _uuid = Uuid();

  @override
  Future<void> build() async {}

  TodoRepository get _repo => ref.read(todoRepositoryProvider);

  Future<Either<Failure, TodoEntity>> create({
    required String title,
    String? notes,
    DateTime? dueDate,
    DateTime? reminder,
    TaskPriority priority = TaskPriority.none,
    String? categoryId,
    List<String> tags = const [],
    RecurrenceType recurrence = RecurrenceType.none,
    int? estimatedMinutes,
  }) async {
    final now = DateTime.now();
    final entity = TodoEntity(
      id: _uuid.v4(),
      title: title.trim(),
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      dueDate: dueDate,
      reminderTime: reminder,
      priority: priority,
      categoryId: categoryId,
      tags: tags,
      recurrence: recurrence,
      estimatedMinutes: estimatedMinutes,
      createdAt: now,
      updatedAt: now,
    );
    state = const AsyncValue.loading();
    final result = await _repo.createTodo(entity);
    state = const AsyncValue.data(null);

    // Schedule alarm if the task has a due date with a specific time.
    result.fold((_) {}, (task) {
      if (task.dueDate != null) {
        unawaited(
          AlarmService.instance.scheduleAlarm(
            taskId: task.id,
            taskTitle: task.title,
            alarmTime: task.dueDate!,
          ),
        );
      }
    });

    return result;
  }

  Future<Either<Failure, TodoEntity>> updateTodo(TodoEntity todo) async {
    final result = await _repo.updateTodo(todo);
    result.fold((_) {}, (updated) {
      if (updated.dueDate != null && !updated.isCompleted) {
        unawaited(
          AlarmService.instance.cancelAlarm(updated.id).then((_) =>
            AlarmService.instance.scheduleAlarm(
              taskId: updated.id,
              taskTitle: updated.title,
              alarmTime: updated.dueDate!,
            ),
          ),
        );
      } else {
        unawaited(AlarmService.instance.cancelAlarm(updated.id));
      }
    });
    return result;
  }

  Future<Either<Failure, TodoEntity>> toggleComplete(TodoEntity todo) async {
    final now = DateTime.now();
    final markingComplete = !todo.isCompleted;
    final updated = todo.copyWith(
      isCompleted: markingComplete,
      completedAt: markingComplete ? now : null,
      clearCompletedAt: !markingComplete,
      updatedAt: now,
    );
    final result = await _repo.updateTodo(updated);
    if (markingComplete) {
      // Cancel alarm when task is ticked off.
      unawaited(AlarmService.instance.cancelAlarm(todo.id));
    }
    return result;
  }

  Future<Either<Failure, TodoEntity>> togglePin(TodoEntity todo) {
    return _repo.updateTodo(
      todo.copyWith(isPinned: !todo.isPinned, updatedAt: DateTime.now()),
    );
  }

  Future<Either<Failure, void>> archive(TodoEntity todo) {
    return _repo.updateTodo(
      todo.copyWith(isArchived: true, updatedAt: DateTime.now()),
    );
  }

  Future<Either<Failure, void>> delete(String id) {
    unawaited(AlarmService.instance.cancelAlarm(id));
    return _repo.deleteTodo(id);
  }

  Future<Either<Failure, void>> permanentlyDelete(String id) =>
      _repo.permanentlyDeleteTodo(id);

  Future<Either<Failure, void>> restore(String id) => _repo.restoreTodo(id);

  Future<Either<Failure, void>> emptyTrash() => _repo.emptyTrash();

  Future<Either<Failure, void>> reorder(List<String> orderedIds) =>
      _repo.reorderTodos(orderedIds);

  Future<void> purgeExpiredTrash(int? retentionDays) async {
    if (retentionDays == null) return;

    final cutoff = DateTime.now().subtract(Duration(days: retentionDays));
    final local = ref.read(todoLocalDataSourceProvider);
    final expiredIds = local
        .getAll()
        .map((model) => model.toEntity())
        .where((todo) => todo.isDeleted && todo.updatedAt.isBefore(cutoff))
        .map((todo) => todo.id)
        .toList();

    for (final id in expiredIds) {
      await _repo.permanentlyDeleteTodo(id);
    }
  }
}
