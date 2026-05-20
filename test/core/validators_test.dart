import 'package:flutter_test/flutter_test.dart';
import 'package:premium_todo_app/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('returns null for a valid email', () {
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email('a.b+tag@sub.example.co'), isNull);
    });

    test('returns an error for an empty value', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });

    test('returns an error for malformed emails', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('foo@'), isNotNull);
      expect(Validators.email('@bar.com'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('accepts strong passwords of 8+ characters with uppercase and digit', () {
      expect(Validators.password('Hunter22'), isNull);
      expect(Validators.password('Passw0rd'), isNull);
    });

    test('rejects short passwords', () {
      expect(Validators.password('short'), isNotNull);
    });

    test('rejects empty passwords', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password(null), isNotNull);
    });
  });

  group('Validators.taskTitle', () {
    test('accepts non-empty titles within limit', () {
      expect(Validators.taskTitle('Buy milk'), isNull);
    });

    test('rejects empty titles', () {
      expect(Validators.taskTitle(''), isNotNull);
      expect(Validators.taskTitle('   '), isNotNull);
    });
  });
}
