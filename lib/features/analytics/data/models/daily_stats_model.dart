import 'package:hive/hive.dart';

import '../../domain/entities/daily_stats_entity.dart';

part 'daily_stats_model.g.dart';

@HiveType(typeId: 5)
class DailyStatsModel extends HiveObject {
  /// Stored normalised to midnight (00:00:00) for the given day.
  @HiveField(0)
  final DateTime date;

  @HiveField(1)
  final int completedCount;

  @HiveField(2)
  final int createdCount;

  @HiveField(3)
  final int focusMinutes;

  @HiveField(4)
  final int pomodoroSessionsCompleted;

  DailyStatsModel({
    required this.date,
    required this.completedCount,
    required this.createdCount,
    required this.focusMinutes,
    required this.pomodoroSessionsCompleted,
  });

  factory DailyStatsModel.fromEntity(DailyStatsEntity entity) {
    return DailyStatsModel(
      date: DateTime(entity.date.year, entity.date.month, entity.date.day),
      completedCount: entity.completedCount,
      createdCount: entity.createdCount,
      focusMinutes: entity.focusMinutes,
      pomodoroSessionsCompleted: entity.pomodoroSessionsCompleted,
    );
  }

  DailyStatsEntity toEntity() {
    return DailyStatsEntity(
      date: date,
      completedCount: completedCount,
      createdCount: createdCount,
      focusMinutes: focusMinutes,
      pomodoroSessionsCompleted: pomodoroSessionsCompleted,
    );
  }
}
