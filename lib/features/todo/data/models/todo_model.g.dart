// GENERATED CODE - Run `dart run build_runner build` to regenerate.
// This is a hand-maintained stub so the project compiles before codegen runs.
// After running build_runner, this file will be auto-overwritten.

// ignore_for_file: type=lint, duplicate_ignore

part of 'todo_model.dart';

class TodoModelAdapter extends TypeAdapter<TodoModel> {
  @override
  final int typeId = 0;

  @override
  TodoModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TodoModel(
      id: fields[0] as String,
      title: fields[1] as String,
      notes: fields[2] as String?,
      isCompleted: fields[3] as bool? ?? false,
      dueDate: fields[4] as DateTime?,
      reminderTime: fields[5] as DateTime?,
      priorityValue: fields[6] as int? ?? 0,
      categoryId: fields[7] as String?,
      tags: (fields[8] as List?)?.cast<String>() ?? const [],
      subtasks: (fields[9] as List?)?.cast<SubtaskModel>() ?? const [],
      recurrenceName: fields[10] as String? ?? 'none',
      isPinned: fields[11] as bool? ?? false,
      isArchived: fields[12] as bool? ?? false,
      isDeleted: fields[13] as bool? ?? false,
      sortOrder: fields[14] as int? ?? 0,
      createdAt: fields[15] as DateTime,
      updatedAt: fields[16] as DateTime,
      completedAt: fields[17] as DateTime?,
      attachmentIds: (fields[18] as List?)?.cast<String>() ?? const [],
      completionHistory: (fields[19] as List?)?.cast<DateTime>() ?? const [],
      estimatedMinutes: fields[20] as int?,
      focusMinutes: fields[21] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, TodoModel obj) {
    writer
      ..writeByte(22)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.title)
      ..writeByte(2)..write(obj.notes)
      ..writeByte(3)..write(obj.isCompleted)
      ..writeByte(4)..write(obj.dueDate)
      ..writeByte(5)..write(obj.reminderTime)
      ..writeByte(6)..write(obj.priorityValue)
      ..writeByte(7)..write(obj.categoryId)
      ..writeByte(8)..write(obj.tags)
      ..writeByte(9)..write(obj.subtasks)
      ..writeByte(10)..write(obj.recurrenceName)
      ..writeByte(11)..write(obj.isPinned)
      ..writeByte(12)..write(obj.isArchived)
      ..writeByte(13)..write(obj.isDeleted)
      ..writeByte(14)..write(obj.sortOrder)
      ..writeByte(15)..write(obj.createdAt)
      ..writeByte(16)..write(obj.updatedAt)
      ..writeByte(17)..write(obj.completedAt)
      ..writeByte(18)..write(obj.attachmentIds)
      ..writeByte(19)..write(obj.completionHistory)
      ..writeByte(20)..write(obj.estimatedMinutes)
      ..writeByte(21)..write(obj.focusMinutes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TodoModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SubtaskModelAdapter extends TypeAdapter<SubtaskModel> {
  @override
  final int typeId = 1;

  @override
  SubtaskModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SubtaskModel(
      id: fields[0] as String,
      title: fields[1] as String,
      isCompleted: fields[2] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, SubtaskModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.title)
      ..writeByte(2)..write(obj.isCompleted);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubtaskModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
