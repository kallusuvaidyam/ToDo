import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/repositories/category_repository.dart';
import '../datasources/category_local_datasource.dart';
import '../models/category_model.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final CategoryLocalDataSource _local;

  CategoryRepositoryImpl(this._local);

  @override
  Stream<List<CategoryEntity>> watchCategories() async* {
    yield _readAllSorted();
    await for (final _ in _local.watch()) {
      yield _readAllSorted();
    }
  }

  List<CategoryEntity> _readAllSorted() {
    final list = _local
        .getAll()
        .map((m) => m.toEntity())
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  @override
  Either<Failure, List<CategoryEntity>> getCategories() {
    try {
      final entities = _readAllSorted();
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('getCategories unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, CategoryEntity>> createCategory(
    CategoryEntity entity,
  ) async {
    try {
      await _local.upsert(CategoryModel.fromEntity(entity));
      return Right(entity);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('createCategory unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, CategoryEntity>> updateCategory(
    CategoryEntity entity,
  ) async {
    try {
      await _local.upsert(CategoryModel.fromEntity(entity));
      return Right(entity);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('updateCategory unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteCategory(String id) async {
    try {
      await _local.delete(id);
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, st) {
      AppLogger.e('deleteCategory unexpected error', e, st);
      return const Left(UnknownFailure());
    }
  }
}
