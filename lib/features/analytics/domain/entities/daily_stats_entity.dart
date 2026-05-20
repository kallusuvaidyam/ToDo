import 'dart:math';

import 'package:equatable/equatable.dart';

class DailyStatsEntity extends Equatable {
  final DateTime date;
  final int completedCount;
  final int createdCount;
  final int focusMinutes;
  final int pomodoroSessionsCompleted;

  const DailyStatsEntity({
    required this.date,
    required this.completedCount,
    required this.createdCount,
    required this.focusMinutes,
    required this.pomodoroSessionsCompleted,
  });

  /// Ratio of completed tasks to created tasks for the day.
  /// Returns a value in [0.0, 1.0]. Guards against division by zero.
  double get completionRate => completedCount / max(createdCount, 1);

  DailyStatsEntity copyWith({
    DateTime? date,
    int? completedCount,
    int? createdCount,
    int? focusMinutes,
    int? pomodoroSessionsCompleted,
  }) {
    return DailyStatsEntity(
      date: date ?? this.date,
      completedCount: completedCount ?? this.completedCount,
      createdCount: createdCount ?? this.createdCount,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      pomodoroSessionsCompleted:
          pomodoroSessionsCompleted ?? this.pomodoroSessionsCompleted,
    );
  }

  @override
  List<Object?> get props => [
        date,
        completedCount,
        createdCount,
        focusMinutes,
        pomodoroSessionsCompleted,
      ];
}
