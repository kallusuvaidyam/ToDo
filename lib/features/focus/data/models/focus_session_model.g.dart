// GENERATED CODE - Run `dart run build_runner build` to regenerate.

// ignore_for_file: type=lint, duplicate_ignore

part of 'focus_session_model.dart';

class FocusSessionModelAdapter extends TypeAdapter<FocusSessionModel> {
  @override
  final int typeId = 3;

  @override
  FocusSessionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FocusSessionModel(
      id: fields[0] as String,
      todoId: fields[1] as String?,
      startedAt: fields[2] as DateTime,
      endedAt: fields[3] as DateTime,
      durationMinutes: fields[4] as int,
      sessionType: fields[5] as int? ?? 0,
      wasCompleted: fields[6] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, FocusSessionModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.todoId)
      ..writeByte(2)..write(obj.startedAt)
      ..writeByte(3)..write(obj.endedAt)
      ..writeByte(4)..write(obj.durationMinutes)
      ..writeByte(5)..write(obj.sessionType)
      ..writeByte(6)..write(obj.wasCompleted);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusSessionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
