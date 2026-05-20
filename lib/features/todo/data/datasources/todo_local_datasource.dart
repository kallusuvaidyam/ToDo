import 'dart:async';

import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/todo_model.dart';

abstract interface class TodoLocalDataSource {
  List<TodoModel> getAll();
  TodoModel? getById(String id);
  Future<void> upsert(TodoModel todo);
  Future<void> delete(String id);
  Future<void> clearAll();
  Stream<BoxEvent> watch();
}

class TodoLocalDataSourceImpl implements TodoLocalDataSource {
  final Box<TodoModel> _box;
  TodoLocalDataSourceImpl(this._box);

  @override
  List<TodoModel> getAll() {
    try {
      return _box.values.toList();
    } catch (e, st) {
      AppLogger.e('TodoLocalDataSource.getAll failed', e, st);
      throw CacheException('Failed to load todos: $e');
    }
  }

  @override
  TodoModel? getById(String id) {
    try {
      return _box.get(id);
    } catch (e, st) {
      AppLogger.e('TodoLocalDataSource.getById failed', e, st);
      throw CacheException('Failed to load todo: $e');
    }
  }

  @override
  Future<void> upsert(TodoModel todo) async {
    try {
      await _box.put(todo.id, todo);
    } catch (e, st) {
      AppLogger.e('TodoLocalDataSource.upsert failed', e, st);
      throw CacheException('Failed to save todo: $e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _box.delete(id);
    } catch (e, st) {
      AppLogger.e('TodoLocalDataSource.delete failed', e, st);
      throw CacheException('Failed to delete todo: $e');
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      await _box.clear();
    } catch (e, st) {
      AppLogger.e('TodoLocalDataSource.clearAll failed', e, st);
      throw CacheException('Failed to clear todos: $e');
    }
  }

  @override
  Stream<BoxEvent> watch() => _box.watch();
}

/// Opens the Hive box. Call from app bootstrap.
Future<Box<TodoModel>> openTodoBox() async {
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(TodoModelAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(SubtaskModelAdapter());
  }
  return Hive.openBox<TodoModel>(AppConstants.todosBox);
}
