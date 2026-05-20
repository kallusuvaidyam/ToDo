// GENERATED CODE - Run `dart run build_runner build` to regenerate.

// ignore_for_file: type=lint, duplicate_ignore

part of 'daily_stats_model.dart';

class DailyStatsModelAdapter extends TypeAdapter<DailyStatsModel> {
  @override
  final int typeId = 5;

  @override
  DailyStatsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DailyStatsModel(
      date: fields[0] as DateTime,
      completedCount: fields[1] as int? ?? 0,
      createdCount: fields[2] as int? ?? 0,
      focusMinutes: fields[3] as int? ?? 0,
      pomodoroSessionsCompleted: fields[4] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, DailyStatsModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)..write(obj.date)
      ..writeByte(1)..write(obj.completedCount)
      ..writeByte(2)..write(obj.createdCount)
      ..writeByte(3)..write(obj.focusMinutes)
      ..writeByte(4)..write(obj.pomodoroSessionsCompleted);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyStatsModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
