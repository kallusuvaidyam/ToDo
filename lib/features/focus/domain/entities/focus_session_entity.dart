import 'package:equatable/equatable.dart';

enum FocusSessionType {
  work(0),
  shortBreak(1),
  longBreak(2);

  final int value;
  const FocusSessionType(this.value);

  static FocusSessionType fromValue(int value) =>
      FocusSessionType.values.firstWhere(
        (t) => t.value == value,
        orElse: () => FocusSessionType.work,
      );
}

class FocusSessionEntity extends Equatable {
  final String id;
  final String? todoId;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationMinutes;
  final FocusSessionType type;
  final bool wasCompleted;

  const FocusSessionEntity({
    required this.id,
    this.todoId,
    required this.startedAt,
    required this.endedAt,
    required this.durationMinutes,
    required this.type,
    required this.wasCompleted,
  });

  bool get isWorkSession => type == FocusSessionType.work;

  FocusSessionEntity copyWith({
    String? id,
    String? todoId,
    DateTime? startedAt,
    DateTime? endedAt,
    int? durationMinutes,
    FocusSessionType? type,
    bool? wasCompleted,
    bool clearTodoId = false,
  }) {
    return FocusSessionEntity(
      id: id ?? this.id,
      todoId: clearTodoId ? null : (todoId ?? this.todoId),
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      type: type ?? this.type,
      wasCompleted: wasCompleted ?? this.wasCompleted,
    );
  }

  @override
  List<Object?> get props => [
        id,
        todoId,
        startedAt,
        endedAt,
        durationMinutes,
        type,
        wasCompleted,
      ];
}
