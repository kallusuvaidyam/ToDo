import 'package:hive/hive.dart';

import '../../domain/entities/category_entity.dart';

part 'category_model.g.dart';

@HiveType(typeId: 2)
class CategoryModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String colorHex;

  @HiveField(3)
  final int iconCodePoint;

  @HiveField(4)
  final int sortOrder;

  @HiveField(5)
  final DateTime createdAt;

  CategoryModel({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.iconCodePoint,
    this.sortOrder = 0,
    required this.createdAt,
  });

  factory CategoryModel.fromEntity(CategoryEntity entity) {
    return CategoryModel(
      id: entity.id,
      name: entity.name,
      colorHex: entity.colorHex,
      iconCodePoint: entity.iconCodePoint,
      sortOrder: entity.sortOrder,
      createdAt: entity.createdAt,
    );
  }

  CategoryEntity toEntity() {
    return CategoryEntity(
      id: id,
      name: name,
      colorHex: colorHex,
      iconCodePoint: iconCodePoint,
      sortOrder: sortOrder,
      createdAt: createdAt,
    );
  }
}
