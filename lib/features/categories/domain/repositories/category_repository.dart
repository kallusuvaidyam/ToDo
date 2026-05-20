import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/category_entity.dart';

abstract interface class CategoryRepository {
  Stream<List<CategoryEntity>> watchCategories();
  Either<Failure, List<CategoryEntity>> getCategories();
  Future<Either<Failure, CategoryEntity>> createCategory(CategoryEntity entity);
  Future<Either<Failure, CategoryEntity>> updateCategory(CategoryEntity entity);
  Future<Either<Failure, void>> deleteCategory(String id);
}
