import 'package:flutter_test/flutter_test.dart';
import 'package:premium_todo_app/core/utils/date_formatter.dart';

void main() {
  group('DateFormatter.isSameDay', () {
    test('returns true for same calendar day', () {
      final a = DateTime(2026, 5, 19, 8);
      final b = DateTime(2026, 5, 19, 23, 59);
      expect(DateFormatter.isSameDay(a, b), isTrue);
    });

    test('returns false for different days', () {
      final a = DateTime(2026, 5, 19);
      final b = DateTime(2026, 5, 20);
      expect(DateFormatter.isSameDay(a, b), isFalse);
    });
  });

  group('DateFormatter.isOverdue', () {
    test('returns true for a past date', () {
      final past = DateTime.now().subtract(const Duration(days: 1));
      expect(DateFormatter.isOverdue(past), isTrue);
    });

    test('returns false for a future date', () {
      final future = DateTime.now().add(const Duration(days: 1));
      expect(DateFormatter.isOverdue(future), isFalse);
    });
  });
}
