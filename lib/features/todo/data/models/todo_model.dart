import 'package:hive/hive.dart';

import '../../domain/entities/task_priority.dart';
import '../../domain/entities/todo_entity.dart';

part 'todo_model.g.dart';

@HiveType(typeId: 0)
class TodoModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String? notes;

  @HiveField(3)
  final bool isCompleted;

  @HiveField(4)
  final DateTime? dueDate;

  @HiveField(5)
  final DateTime? reminderTime;

  @HiveField(6)
  final int priorityValue;

  @HiveField(7)
  final String? categoryId;

  @HiveField(8)
  final List<String> tags;

  @HiveField(9)
  final List<SubtaskModel> subtasks;

  @HiveField(10)
  final String recurrenceName;

  @HiveField(11)
  final bool isPinned;

  @HiveField(12)
  final bool isArchived;

  @HiveField(13)
  final bool isDeleted;

  @HiveField(14)
  final int sortOrder;

  @HiveField(15)
  final DateTime createdAt;

  @HiveField(16)
  final DateTime updatedAt;

  @HiveField(17)
  final DateTime? completedAt;

  @HiveField(18)
  final List<String> attachmentIds;

  @HiveField(19)
  final List<DateTime> completionHistory;

  @HiveField(20)
  final int? estimatedMinutes;

  @HiveField(21)
  final int focusMinutes;

  TodoModel({
    required this.id,
    required this.title,
    this.notes,
    this.isCompleted = false,
    this.dueDate,
    this.reminderTime,
    this.priorityValue = 0,
    this.categoryId,
    this.tags = const [],
    this.subtasks = const [],
    this.recurrenceName = 'none',
    this.isPinned = false,
    this.isArchived = false,
    this.isDeleted = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.attachmentIds = const [],
    this.completionHistory = const [],
    this.estimatedMinutes,
    this.focusMinutes = 0,
  });

  factory TodoModel.fromEntity(TodoEntity entity) {
    return TodoModel(
      id: entity.id,
      title: entity.title,
      notes: entity.notes,
      isCompleted: entity.isCompleted,
      dueDate: entity.dueDate,
      reminderTime: entity.reminderTime,
      priorityValue: entity.priority.value,
      categoryId: entity.categoryId,
      tags: entity.tags,
      subtasks: entity.subtasks.map(SubtaskModel.fromEntity).toList(),
      recurrenceName: entity.recurrence.name,
      isPinned: entity.isPinned,
      isArchived: entity.isArchived,
      isDeleted: entity.isDeleted,
      sortOrder: entity.sortOrder,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      completedAt: entity.completedAt,
      attachmentIds: entity.attachmentIds,
      completionHistory: entity.completionHistory,
      estimatedMinutes: entity.estimatedMinutes,
      focusMinutes: entity.focusMinutes,
    );
  }

  TodoEntity toEntity() {
    return TodoEntity(
      id: id,
      title: title,
      notes: notes,
      isCompleted: isCompleted,
      dueDate: dueDate,
      reminderTime: reminderTime,
      priority: TaskPriority.fromValue(priorityValue),
      categoryId: categoryId,
      tags: tags,
      subtasks: subtasks.map((s) => s.toEntity()).toList(),
      recurrence: RecurrenceType.fromString(recurrenceName),
      isPinned: isPinned,
      isArchived: isArchived,
      isDeleted: isDeleted,
      sortOrder: sortOrder,
      createdAt: createdAt,
      updatedAt: updatedAt,
      completedAt: completedAt,
      attachmentIds: attachmentIds,
      completionHistory: completionHistory,
      estimatedMinutes: estimatedMinutes,
      focusMinutes: focusMinutes,
    );
  }
}

@HiveType(typeId: 1)
class SubtaskModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final bool isCompleted;

  SubtaskModel({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  factory SubtaskModel.fromEntity(SubtaskEntity entity) => SubtaskModel(
        id: entity.id,
        title: entity.title,
        isCompleted: entity.isCompleted,
      );

  SubtaskEntity toEntity() => SubtaskEntity(
        id: id,
        title: title,
        isCompleted: isCompleted,
      );
}
