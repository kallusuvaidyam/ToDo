import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/focus_session_entity.dart';

abstract interface class FocusRepository {
  /// Live stream of all sessions sorted by startedAt descending.
  Stream<List<FocusSessionEntity>> watchSessions();

  /// All sessions sorted by startedAt descending.
  Either<Failure, List<FocusSessionEntity>> getSessions();

  /// Sessions linked to a specific todo.
  Either<Failure, List<FocusSessionEntity>> getSessionsByTodoId(String todoId);

  /// Sessions whose startedAt falls within [[from], [to]].
  Either<Failure, List<FocusSessionEntity>> getSessionsInRange(
    DateTime from,
    DateTime to,
  );

  Future<Either<Failure, FocusSessionEntity>> saveSession(
    FocusSessionEntity entity,
  );

  Future<Either<Failure, void>> deleteSession(String id);
}
