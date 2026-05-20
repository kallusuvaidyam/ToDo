import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../data/datasources/category_local_datasource.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository_impl.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/repositories/category_repository.dart';

/// Hive box must be opened in main() and injected via overrideWithValue.
final categoryBoxProvider = Provider<Box<CategoryModel>>((ref) {
  throw UnimplementedError('categoryBoxProvider must be overridden in main()');
});

final categoryLocalDataSourceProvider = Provider<CategoryLocalDataSource>(
  (ref) => CategoryLocalDataSourceImpl(ref.watch(categoryBoxProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepositoryImpl(ref.watch(categoryLocalDataSourceProvider)),
);

/// Live stream of all categories sorted by sortOrder.
final categoriesStreamProvider = StreamProvider<List<CategoryEntity>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchCategories(),
);

/// Map from categoryId → CategoryEntity for O(1) lookup.
final categoryMapProvider = Provider<Map<String, CategoryEntity>>((ref) {
  final cats = ref.watch(categoriesStreamProvider).valueOrNull ?? const [];
  return {for (final c in cats) c.id: c};
});

// ---------------------------------------------------------------------------
// Default categories
// ---------------------------------------------------------------------------

/// Pre-defined categories seeded on first launch.
final List<_DefaultCategory> _defaultCategoryDefinitions = [
  _DefaultCategory(
    name: 'Work',
    colorHex: '#2196F3',
    iconCodePoint: Icons.work_outline.codePoint,
  ),
  _DefaultCategory(
    name: 'Personal',
    colorHex: '#9C27B0',
    iconCodePoint: Icons.person_outline.codePoint,
  ),
  _DefaultCategory(
    name: 'Health',
    colorHex: '#4CAF50',
    iconCodePoint: Icons.favorite_outline.codePoint,
  ),
  _DefaultCategory(
    name: 'Shopping',
    colorHex: '#FF9800',
    iconCodePoint: Icons.shopping_bag_outlined.codePoint,
  ),
  _DefaultCategory(
    name: 'Learning',
    colorHex: '#00BCD4',
    iconCodePoint: Icons.school_outlined.codePoint,
  ),
];

class _DefaultCategory {
  final String name;
  final String colorHex;
  final int iconCodePoint;
  const _DefaultCategory({
    required this.name,
    required this.colorHex,
    required this.iconCodePoint,
  });
}

// ---------------------------------------------------------------------------
// Controller
// ---------------------------------------------------------------------------

/// Notifier for create / update / delete actions.
final categoryControllerProvider =
    AsyncNotifierProvider<CategoryController, void>(CategoryController.new);

class CategoryController extends AsyncNotifier<void> {
  static const _uuid = Uuid();

  @override
  Future<void> build() async {}

  CategoryRepository get _repo => ref.read(categoryRepositoryProvider);

  Future<Either<Failure, CategoryEntity>> create({
    required String name,
    required String colorHex,
    required int iconCodePoint,
  }) async {
    final existing = ref.read(categoriesStreamProvider).valueOrNull ?? const [];
    final entity = CategoryEntity(
      id: _uuid.v4(),
      name: name.trim(),
      colorHex: colorHex,
      iconCodePoint: iconCodePoint,
      sortOrder: existing.length,
      createdAt: DateTime.now(),
    );
    state = const AsyncValue.loading();
    final result = await _repo.createCategory(entity);
    state = const AsyncValue.data(null);
    return result;
  }

  Future<Either<Failure, CategoryEntity>> updateCategory(
    CategoryEntity category,
  ) async {
    state = const AsyncValue.loading();
    final result = await _repo.updateCategory(category);
    state = const AsyncValue.data(null);
    return result;
  }

  Future<Either<Failure, void>> delete(String id) async {
    state = const AsyncValue.loading();
    final result = await _repo.deleteCategory(id);
    state = const AsyncValue.data(null);
    return result;
  }

  Future<void> seedDefaultCategoriesIfEmpty() async {
    final existing = ref.read(categoriesStreamProvider).valueOrNull ?? const [];

    // Prevent duplicate seeding
    final existingNames =
        existing.map((e) => e.name.trim().toLowerCase()).toSet();

    if (existingNames.contains('work')) return;

    final now = DateTime.now();

    for (var i = 0; i < _defaultCategoryDefinitions.length; i++) {
      final def = _defaultCategoryDefinitions[i];

      // Skip if already exists
      if (existingNames.contains(def.name.toLowerCase())) {
        continue;
      }

      final entity = CategoryEntity(
        id: _uuid.v4(),
        name: def.name,
        colorHex: def.colorHex,
        iconCodePoint: def.iconCodePoint,
        sortOrder: i,
        createdAt: now,
      );

      await _repo.createCategory(entity);
    }
  }
}
