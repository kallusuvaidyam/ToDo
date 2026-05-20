import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/category_model.dart';

abstract interface class CategoryLocalDataSource {
  List<CategoryModel> getAll();
  CategoryModel? getById(String id);
  Future<void> upsert(CategoryModel model);
  Future<void> delete(String id);
  Stream<BoxEvent> watch();
}

class CategoryLocalDataSourceImpl implements CategoryLocalDataSource {
  final Box<CategoryModel> _box;
  CategoryLocalDataSourceImpl(this._box);

  @override
  List<CategoryModel> getAll() {
    try {
      return _box.values.toList();
    } catch (e, st) {
      AppLogger.e('CategoryLocalDataSource.getAll failed', e, st);
      throw CacheException('Failed to load categories: $e');
    }
  }

  @override
  CategoryModel? getById(String id) {
    try {
      return _box.get(id);
    } catch (e, st) {
      AppLogger.e('CategoryLocalDataSource.getById failed', e, st);
      throw CacheException('Failed to load category: $e');
    }
  }

  @override
  Future<void> upsert(CategoryModel model) async {
    try {
      await _box.put(model.id, model);
    } catch (e, st) {
      AppLogger.e('CategoryLocalDataSource.upsert failed', e, st);
      throw CacheException('Failed to save category: $e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _box.delete(id);
    } catch (e, st) {
      AppLogger.e('CategoryLocalDataSource.delete failed', e, st);
      throw CacheException('Failed to delete category: $e');
    }
  }

  @override
  Stream<BoxEvent> watch() => _box.watch();
}

/// Opens the Hive box. Call from app bootstrap.
Future<Box<CategoryModel>> openCategoryBox() async {
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(CategoryModelAdapter());
  }
  return Hive.openBox<CategoryModel>(AppConstants.categoriesBox);
}
