import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/focus_session_model.dart';

abstract interface class FocusLocalDataSource {
  /// Returns all sessions sorted by startedAt descending (newest first).
  List<FocusSessionModel> getAll();

  /// Returns all sessions linked to [todoId], sorted by startedAt descending.
  List<FocusSessionModel> getByTodoId(String todoId);

  /// Returns sessions whose startedAt falls within [[from], [to]], sorted
  /// by startedAt descending.
  List<FocusSessionModel> getSessionsInRange(DateTime from, DateTime to);

  Future<void> save(FocusSessionModel model);
  Future<void> delete(String id);
  Stream<BoxEvent> watch();
}

class FocusLocalDataSourceImpl implements FocusLocalDataSource {
  final Box<FocusSessionModel> _box;
  FocusLocalDataSourceImpl(this._box);

  @override
  List<FocusSessionModel> getAll() {
    try {
      return _box.values.toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    } catch (e, st) {
      AppLogger.e('FocusLocalDataSource.getAll failed', e, st);
      throw CacheException('Failed to load focus sessions: $e');
    }
  }

  @override
  List<FocusSessionModel> getByTodoId(String todoId) {
    try {
      return _box.values
          .where((s) => s.todoId == todoId)
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    } catch (e, st) {
      AppLogger.e('FocusLocalDataSource.getByTodoId failed', e, st);
      throw CacheException('Failed to load focus sessions for todo: $e');
    }
  }

  @override
  List<FocusSessionModel> getSessionsInRange(DateTime from, DateTime to) {
    try {
      return _box.values
          .where(
            (s) => !s.startedAt.isBefore(from) && !s.startedAt.isAfter(to),
          )
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    } catch (e, st) {
      AppLogger.e('FocusLocalDataSource.getSessionsInRange failed', e, st);
      throw CacheException('Failed to load focus sessions in range: $e');
    }
  }

  @override
  Future<void> save(FocusSessionModel model) async {
    try {
      await _box.put(model.id, model);
    } catch (e, st) {
      AppLogger.e('FocusLocalDataSource.save failed', e, st);
      throw CacheException('Failed to save focus session: $e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _box.delete(id);
    } catch (e, st) {
      AppLogger.e('FocusLocalDataSource.delete failed', e, st);
      throw CacheException('Failed to delete focus session: $e');
    }
  }

  @override
  Stream<BoxEvent> watch() => _box.watch();
}

/// Opens the Hive box. Call from app bootstrap.
Future<Box<FocusSessionModel>> openFocusSessionBox() async {
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(FocusSessionModelAdapter());
  }
  return Hive.openBox<FocusSessionModel>(AppConstants.focusSessionsBox);
}
