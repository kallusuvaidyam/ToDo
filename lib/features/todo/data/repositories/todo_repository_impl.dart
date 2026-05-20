import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/repositories/todo_repository.dart';
import '../datasources/todo_local_datasource.dart';
import '../models/todo_model.dart';

class TodoRepositoryImpl implements TodoRepository {
  final TodoLocalDataSource _local;

  TodoRepositoryImpl(this._local);

  @override
  Future<Either<Failure, List<TodoEntity>>> getAllTodos() async {
    try {
      final models = _local.getAll();
      final entities = models
          .where((m) => !m.isDeleted && !m.isArchived)
          .map((m) => m.toEntity())
          .toList()
        ..sort(_sortTodos);
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('getAllTodos unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<TodoEntity>>> getTodosByCategory(
    String? categoryId,
  ) async {
    final result = await getAllTodos();
    return result.map(
      (todos) => todos.where((t) => t.categoryId == categoryId).toList(),
    );
  }

  @override
  Future<Either<Failure, TodoEntity>> getTodoById(String id) async {
    try {
      final model = _local.getById(id);
      if (model == null) {
        return const Left(CacheFailure('Todo not found'));
      }
      return Right(model.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Stream<List<TodoEntity>> watchTodos() async* {
    yield _readAllVisible();
    await for (final _ in _local.watch()) {
      yield _readAllVisible();
    }
  }

  List<TodoEntity> _readAllVisible() {
    final list = _local
        .getAll()
        .where((m) => !m.isDeleted && !m.isArchived)
        .map((m) => m.toEntity())
        .toList()
      ..sort(_sortTodos);
    return list;
  }

  @override
  Future<Either<Failure, TodoEntity>> createTodo(TodoEntity todo) async {
    try {
      await _local.upsert(TodoModel.fromEntity(todo));
      return Right(todo);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, TodoEntity>> updateTodo(TodoEntity todo) async {
    try {
      final updated = todo.copyWith(updatedAt: DateTime.now());
      await _local.upsert(TodoModel.fromEntity(updated));
      return Right(updated);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTodo(String id) async {
    try {
      final existing = _local.getById(id);
      if (existing == null) return const Right(null);
      final entity = existing.toEntity().copyWith(
            isDeleted: true,
            updatedAt: DateTime.now(),
          );
      await _local.upsert(TodoModel.fromEntity(entity));
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> permanentlyDeleteTodo(String id) async {
    try {
      await _local.delete(id);
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> restoreTodo(String id) async {
    try {
      final existing = _local.getById(id);
      if (existing == null) return const Left(CacheFailure('Todo not found'));
      final entity = existing.toEntity().copyWith(
            isDeleted: false,
            isArchived: false,
            updatedAt: DateTime.now(),
          );
      await _local.upsert(TodoModel.fromEntity(entity));
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> emptyTrash() async {
    try {
      final trash = _local.getAll().where((t) => t.isDeleted).toList();
      for (final t in trash) {
        await _local.delete(t.id);
      }
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<TodoEntity>>> searchTodos(String query) async {
    final result = await getAllTodos();
    return result.map((todos) {
      final q = query.trim().toLowerCase();
      if (q.isEmpty) return todos;
      return todos.where((t) {
        return t.title.toLowerCase().contains(q) ||
            (t.notes?.toLowerCase().contains(q) ?? false) ||
            t.tags.any((tag) => tag.toLowerCase().contains(q));
      }).toList();
    });
  }

  @override
  Future<Either<Failure, void>> reorderTodos(List<String> orderedIds) async {
    try {
      for (var i = 0; i < orderedIds.length; i++) {
        final model = _local.getById(orderedIds[i]);
        if (model == null) continue;
        final updated = model.toEntity().copyWith(
              sortOrder: i,
              updatedAt: DateTime.now(),
            );
        await _local.upsert(TodoModel.fromEntity(updated));
      }
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  /// Sort: pinned first, then incomplete by sortOrder/dueDate, completed last.
  int _sortTodos(TodoEntity a, TodoEntity b) {
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
    if (a.sortOrder != b.sortOrder) return a.sortOrder.compareTo(b.sortOrder);
    final aDue = a.dueDate ?? DateTime(9999);
    final bDue = b.dueDate ?? DateTime(9999);
    final dueCmp = aDue.compareTo(bDue);
    if (dueCmp != 0) return dueCmp;
    return b.createdAt.compareTo(a.createdAt);
  }
}
