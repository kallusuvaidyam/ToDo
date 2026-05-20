import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

enum TaskPriority {
  none(0, 'None'),
  low(1, 'Low'),
  medium(2, 'Medium'),
  high(3, 'High'),
  urgent(4, 'Urgent');

  final int value;
  final String label;
  const TaskPriority(this.value, this.label);

  Color get color {
    switch (this) {
      case TaskPriority.none:
        return AppColors.textMuted;
      case TaskPriority.low:
        return AppColors.priorityLow;
      case TaskPriority.medium:
        return AppColors.priorityMedium;
      case TaskPriority.high:
        return AppColors.priorityHigh;
      case TaskPriority.urgent:
        return AppColors.priorityUrgent;
    }
  }

  IconData get icon {
    switch (this) {
      case TaskPriority.none:
        return Icons.flag_outlined;
      case TaskPriority.low:
        return Icons.flag_outlined;
      case TaskPriority.medium:
        return Icons.flag;
      case TaskPriority.high:
        return Icons.flag;
      case TaskPriority.urgent:
        return Icons.priority_high;
    }
  }

  static TaskPriority fromValue(int value) =>
      TaskPriority.values.firstWhere(
        (p) => p.value == value,
        orElse: () => TaskPriority.none,
      );
}

enum RecurrenceType {
  none('Never'),
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  final String label;
  const RecurrenceType(this.label);

  static RecurrenceType fromString(String? value) =>
      RecurrenceType.values.firstWhere(
        (r) => r.name == value,
        orElse: () => RecurrenceType.none,
      );
}
