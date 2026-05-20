import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/focus_session_entity.dart';
import '../../domain/repositories/focus_repository.dart';
import '../datasources/focus_local_datasource.dart';
import '../models/focus_session_model.dart';

class FocusRepositoryImpl implements FocusRepository {
  final FocusLocalDataSource _local;

  FocusRepositoryImpl(this._local);

  @override
  Stream<List<FocusSessionEntity>> watchSessions() async* {
    yield _readAllSorted();
    await for (final _ in _local.watch()) {
      yield _readAllSorted();
    }
  }

  List<FocusSessionEntity> _readAllSorted() {
    return _local.getAll().map((m) => m.toEntity()).toList();
  }

  @override
  Either<Failure, List<FocusSessionEntity>> getSessions() {
    try {
      final entities = _local.getAll().map((m) => m.toEntity()).toList();
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('getSessions unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Either<Failure, List<FocusSessionEntity>> getSessionsByTodoId(
    String todoId,
  ) {
    try {
      final entities = _local
          .getByTodoId(todoId)
          .map((m) => m.toEntity())
          .toList();
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('getSessionsByTodoId unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Either<Failure, List<FocusSessionEntity>> getSessionsInRange(
    DateTime from,
    DateTime to,
  ) {
    try {
      final entities = _local
          .getSessionsInRange(from, to)
          .map((m) => m.toEntity())
          .toList();
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('getSessionsInRange unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, FocusSessionEntity>> saveSession(
    FocusSessionEntity entity,
  ) async {
    try {
      await _local.save(FocusSessionModel.fromEntity(entity));
      return Right(entity);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('saveSession unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteSession(String id) async {
    try {
      await _local.delete(id);
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('deleteSession unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }
}
