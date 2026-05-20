import 'package:hive/hive.dart';

import '../../domain/entities/focus_session_entity.dart';

part 'focus_session_model.g.dart';

@HiveType(typeId: 3)
class FocusSessionModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String? todoId;

  @HiveField(2)
  final DateTime startedAt;

  @HiveField(3)
  final DateTime endedAt;

  @HiveField(4)
  final int durationMinutes;

  /// 0 = work, 1 = shortBreak, 2 = longBreak
  @HiveField(5)
  final int sessionType;

  @HiveField(6)
  final bool wasCompleted;

  FocusSessionModel({
    required this.id,
    this.todoId,
    required this.startedAt,
    required this.endedAt,
    required this.durationMinutes,
    required this.sessionType,
    required this.wasCompleted,
  });

  factory FocusSessionModel.fromEntity(FocusSessionEntity entity) {
    return FocusSessionModel(
      id: entity.id,
      todoId: entity.todoId,
      startedAt: entity.startedAt,
      endedAt: entity.endedAt,
      durationMinutes: entity.durationMinutes,
      sessionType: entity.type.value,
      wasCompleted: entity.wasCompleted,
    );
  }

  FocusSessionEntity toEntity() {
    return FocusSessionEntity(
      id: id,
      todoId: todoId,
      startedAt: startedAt,
      endedAt: endedAt,
      durationMinutes: durationMinutes,
      type: FocusSessionType.fromValue(sessionType),
      wasCompleted: wasCompleted,
    );
  }
}
