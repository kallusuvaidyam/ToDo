import 'package:equatable/equatable.dart';

import 'task_priority.dart';

class TodoEntity extends Equatable {
  final String id;
  final String title;
  final String? notes;
  final bool isCompleted;
  final DateTime? dueDate;
  final DateTime? reminderTime;
  final TaskPriority priority;
  final String? categoryId;
  final List<String> tags;
  final List<SubtaskEntity> subtasks;
  final RecurrenceType recurrence;
  final bool isPinned;
  final bool isArchived;
  final bool isDeleted;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final List<String> attachmentIds;
  final List<DateTime> completionHistory;
  final int? estimatedMinutes;
  final int focusMinutes;

  const TodoEntity({
    required this.id,
    required this.title,
    this.notes,
    this.isCompleted = false,
    this.dueDate,
    this.reminderTime,
    this.priority = TaskPriority.none,
    this.categoryId,
    this.tags = const [],
    this.subtasks = const [],
    this.recurrence = RecurrenceType.none,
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

  bool get isOverdue =>
      !isCompleted && dueDate != null && dueDate!.isBefore(DateTime.now());

  bool get hasSubtasks => subtasks.isNotEmpty;

  double get subtaskProgress {
    if (subtasks.isEmpty) return isCompleted ? 1.0 : 0.0;
    final done = subtasks.where((s) => s.isCompleted).length;
    return done / subtasks.length;
  }

  TodoEntity copyWith({
    String? id,
    String? title,
    String? notes,
    bool? isCompleted,
    DateTime? dueDate,
    DateTime? reminderTime,
    TaskPriority? priority,
    String? categoryId,
    List<String>? tags,
    List<SubtaskEntity>? subtasks,
    RecurrenceType? recurrence,
    bool? isPinned,
    bool? isArchived,
    bool? isDeleted,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearDueDate = false,
    bool clearReminder = false,
    bool clearCompletedAt = false,
    List<String>? attachmentIds,
    List<DateTime>? completionHistory,
    int? estimatedMinutes,
    bool clearEstimatedMinutes = false,
    int? focusMinutes,
  }) {
    return TodoEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      reminderTime: clearReminder ? null : (reminderTime ?? this.reminderTime),
      priority: priority ?? this.priority,
      categoryId: categoryId ?? this.categoryId,
      tags: tags ?? this.tags,
      subtasks: subtasks ?? this.subtasks,
      recurrence: recurrence ?? this.recurrence,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      attachmentIds: attachmentIds ?? this.attachmentIds,
      completionHistory: completionHistory ?? this.completionHistory,
      estimatedMinutes: clearEstimatedMinutes
          ? null
          : (estimatedMinutes ?? this.estimatedMinutes),
      focusMinutes: focusMinutes ?? this.focusMinutes,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        notes,
        isCompleted,
        dueDate,
        reminderTime,
        priority,
        categoryId,
        tags,
        subtasks,
        recurrence,
        isPinned,
        isArchived,
        isDeleted,
        sortOrder,
        createdAt,
        updatedAt,
        completedAt,
        attachmentIds,
        completionHistory,
        estimatedMinutes,
        focusMinutes,
      ];
}

class SubtaskEntity extends Equatable {
  final String id;
  final String title;
  final bool isCompleted;

  const SubtaskEntity({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  SubtaskEntity copyWith({String? id, String? title, bool? isCompleted}) {
    return SubtaskEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  List<Object?> get props => [id, title, isCompleted];
}
