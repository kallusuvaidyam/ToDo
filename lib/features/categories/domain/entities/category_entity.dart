import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class CategoryEntity extends Equatable {
  final String id;
  final String name;
  final String colorHex;
  final int iconCodePoint;
  final int sortOrder;
  final DateTime createdAt;

  const CategoryEntity({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.iconCodePoint,
    required this.sortOrder,
    required this.createdAt,
  });

  /// Parses [colorHex] (e.g. '#6750A4' or '6750A4') into a [Color].
  /// Falls back to Color(0xFF6750A4) on any parse error.
  Color get color {
    try {
      final hex = colorHex.replaceAll('#', '');
      final value = int.parse(hex, radix: 16);
      return Color(hex.length == 6 ? 0xFF000000 | value : value);
    } catch (_) {
      return const Color(0xFF6750A4);
    }
  }

  /// Returns an [IconData] backed by the stored codePoint.
  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  CategoryEntity copyWith({
    String? id,
    String? name,
    String? colorHex,
    int? iconCodePoint,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return CategoryEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        colorHex,
        iconCodePoint,
        sortOrder,
        createdAt,
      ];
}
