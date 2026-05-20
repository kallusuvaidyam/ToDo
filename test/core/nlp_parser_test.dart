import 'package:flutter_test/flutter_test.dart';
import 'package:premium_todo_app/core/services/nlp_parser_service.dart';
import 'package:premium_todo_app/features/todo/domain/entities/task_priority.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Top-level helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Returns today's date at midnight (time-stripped).
DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

void main() {
  late NlpParserService parser;

  setUp(() {
    parser = NlpParserService.instance;
  });

  group('NlpParserService', () {
    // ─────────────────────────── title extraction ───────────────────────────
    group('title extraction', () {
      test('title is never empty for non-empty input', () {
        final inputs = [
          'Buy groceries',
          'today',
          'at 5pm',
          'every day',
          'Meeting tomorrow at 5pm',
        ];
        for (final input in inputs) {
          final result = parser.parse(input);
          expect(
            result.title,
            isNotEmpty,
            reason: 'Expected non-empty title for input: "$input"',
          );
        }
      });

      test('returns empty title for empty input', () {
        expect(parser.parse('').title, equals(''));
      });

      test('returns empty title for whitespace-only input', () {
        expect(parser.parse('   ').title, equals(''));
      });

      test('preserves special characters in title', () {
        const input = 'Buy milk & eggs — don\'t forget!';
        final result = parser.parse(input);
        expect(result.title, contains('Buy milk'));
        expect(result.title, contains('eggs'));
      });

      test('preserves numbers that are not date/duration tokens', () {
        final result = parser.parse('Buy 3 apples');
        expect(result.title, contains('3'));
      });

      test('preserves original casing', () {
        final result = parser.parse('Buy Organic Milk');
        expect(result.title, equals('Buy Organic Milk'));
      });

      test('leading and trailing whitespace is trimmed', () {
        final result = parser.parse('  Buy milk  ');
        expect(result.title, equals(result.title.trim()));
      });

      test('very long input does not throw', () {
        final longInput = 'Do something important ' * 50;
        expect(() => parser.parse(longInput), returnsNormally);
        final result = parser.parse(longInput);
        expect(result.title, isNotEmpty);
      });
    });

    // ─────────────────────────── date extraction ────────────────────────────
    group('date extraction', () {
      test('parses "today"', () {
        final result = parser.parse('Do something today');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.year, equals(_today().year));
        expect(result.dueDate!.month, equals(_today().month));
        expect(result.dueDate!.day, equals(_today().day));
      });

      test('parses "tomorrow"', () {
        final tomorrow = _today().add(const Duration(days: 1));
        final result = parser.parse('Call dentist tomorrow');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(tomorrow.day));
        expect(result.dueDate!.month, equals(tomorrow.month));
        expect(result.dueDate!.year, equals(tomorrow.year));
      });

      test('parses "yesterday"', () {
        final yesterday = _today().subtract(const Duration(days: 1));
        final result = parser.parse('Log meeting yesterday');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(yesterday.day));
        expect(result.dueDate!.month, equals(yesterday.month));
        expect(result.dueDate!.year, equals(yesterday.year));
      });

      test('parses "next monday"', () {
        final result = parser.parse('Meeting next monday');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.weekday, equals(DateTime.monday));
        // "next monday" must be strictly after today.
        expect(result.dueDate!.isAfter(_today()), isTrue);
      });

      test('parses bare "monday" (next occurrence)', () {
        final result = parser.parse('Standup monday');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.weekday, equals(DateTime.monday));
        // Should not be in the past.
        expect(
          result.dueDate!.isBefore(_today()),
          isFalse,
          reason: 'Bare day name should resolve to the next occurrence, not a past day',
        );
      });

      test('parses "in 3 days"', () {
        final expected = _today().add(const Duration(days: 3));
        final result = parser.parse('Follow up in 3 days');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(expected.day));
        expect(result.dueDate!.month, equals(expected.month));
        expect(result.dueDate!.year, equals(expected.year));
      });

      test('parses "in 2 weeks"', () {
        final expected = _today().add(const Duration(days: 14));
        final result = parser.parse('Review project in 2 weeks');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(expected.day));
        expect(result.dueDate!.month, equals(expected.month));
      });

      test('parses ordinal "25th"', () {
        final result = parser.parse('Pay rent on 25th');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(25));
      });

      test('parses "jan 15"', () {
        final result = parser.parse('Holiday party jan 15');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.month, equals(1));
        expect(result.dueDate!.day, equals(15));
      });

      test('parses "15 january"', () {
        final result = parser.parse('Holiday party 15 january');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.month, equals(1));
        expect(result.dueDate!.day, equals(15));
      });

      test('parses "next week"', () {
        final expected = _today().add(const Duration(days: 7));
        final result = parser.parse('Team sync next week');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(expected.day));
        expect(result.dueDate!.month, equals(expected.month));
      });

      test('parses "next month"', () {
        final now = DateTime.now();
        final result = parser.parse('Annual review next month');
        expect(result.dueDate, isNotNull);
        // Month should be one ahead (with year wrap handled automatically).
        final expectedMonth = now.month == 12 ? 1 : now.month + 1;
        expect(result.dueDate!.month, equals(expectedMonth));
      });

      test('returns null dueDate when no date token is present', () {
        final result = parser.parse('Buy groceries');
        expect(result.dueDate, isNull);
      });
    });

    // ─────────────────────────── time extraction ────────────────────────────
    group('time extraction', () {
      test('parses "5pm"', () {
        final result = parser.parse('Meeting 5pm');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(17));
        expect(result.dueTime!.minute, equals(0));
      });

      test('parses "5:30pm"', () {
        final result = parser.parse('Call at 5:30pm');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(17));
        expect(result.dueTime!.minute, equals(30));
      });

      test('parses "5:30 PM" (uppercase, space separated)', () {
        final result = parser.parse('Appointment at 5:30 PM');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(17));
        expect(result.dueTime!.minute, equals(30));
      });

      test('parses 24-hour "17:30"', () {
        final result = parser.parse('Train departs 17:30');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(17));
        expect(result.dueTime!.minute, equals(30));
      });

      test('parses "9am"', () {
        final result = parser.parse('Gym session 9am');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(9));
        expect(result.dueTime!.minute, equals(0));
      });

      test('parses "noon"', () {
        final result = parser.parse('Lunch at noon');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(12));
        expect(result.dueTime!.minute, equals(0));
      });

      test('parses "midnight"', () {
        final result = parser.parse('Deploy at midnight');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(0));
        expect(result.dueTime!.minute, equals(0));
      });

      test('parses "morning" — maps to 09:00 when no explicit time', () {
        final result = parser.parse('Run in the morning');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(9));
        expect(result.dueTime!.minute, equals(0));
      });

      test('parses "afternoon" — maps to 14:00 when no explicit time', () {
        final result = parser.parse('Doctor visit afternoon');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(14));
        expect(result.dueTime!.minute, equals(0));
      });

      test('parses "evening" — maps to 18:00 when no explicit time', () {
        final result = parser.parse('Dinner plans evening');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(18));
        expect(result.dueTime!.minute, equals(0));
      });

      test('"morning" is not used when an explicit time is also present', () {
        // Explicit time (9am) should take precedence; the vague "morning" word
        // should NOT override an explicit time.
        final result = parser.parse('Morning run at 6am');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(6));
      });

      test('returns null dueTime when no time token is present', () {
        final result = parser.parse('Buy milk');
        expect(result.dueTime, isNull);
      });

      test('12pm is parsed as noon (hour 12)', () {
        final result = parser.parse('Lunch at 12pm');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(12));
      });

      test('12am is parsed as midnight (hour 0)', () {
        final result = parser.parse('Late task at 12am');
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(0));
      });
    });

    // ─────────────────────────── recurrence extraction ──────────────────────
    group('recurrence extraction', () {
      test('parses "every day"', () {
        final result = parser.parse('Meditate every day');
        expect(result.recurrence, equals(RecurrenceType.daily));
      });

      test('parses "daily"', () {
        final result = parser.parse('Daily standup');
        expect(result.recurrence, equals(RecurrenceType.daily));
      });

      test('parses "every monday"', () {
        final result = parser.parse('Team meeting every monday');
        expect(result.recurrence, equals(RecurrenceType.weekly));
      });

      test('parses "weekly"', () {
        final result = parser.parse('Weekly review');
        expect(result.recurrence, equals(RecurrenceType.weekly));
      });

      test('parses "every week"', () {
        final result = parser.parse('Groceries every week');
        expect(result.recurrence, equals(RecurrenceType.weekly));
      });

      test('parses "every month"', () {
        final result = parser.parse('Pay rent every month');
        expect(result.recurrence, equals(RecurrenceType.monthly));
      });

      test('parses "monthly"', () {
        final result = parser.parse('Monthly budget review');
        expect(result.recurrence, equals(RecurrenceType.monthly));
      });

      test('parses "every year"', () {
        final result = parser.parse('File taxes every year');
        expect(result.recurrence, equals(RecurrenceType.yearly));
      });

      test('parses "annually"', () {
        final result = parser.parse('Annual physical annually');
        expect(result.recurrence, equals(RecurrenceType.yearly));
      });

      test('parses "yearly"', () {
        final result = parser.parse('Yearly performance review');
        expect(result.recurrence, equals(RecurrenceType.yearly));
      });

      test('returns null when no recurrence pattern is present', () {
        final result = parser.parse('Buy groceries');
        expect(result.recurrence, isNull);
      });
    });

    // ─────────────────────────── duration extraction ────────────────────────
    group('duration extraction', () {
      test('parses "30 min"', () {
        final result = parser.parse('Quick run 30 min');
        expect(result.estimatedMinutes, equals(30));
      });

      test('parses "2 hours"', () {
        final result = parser.parse('Deep work 2 hours');
        expect(result.estimatedMinutes, equals(120));
      });

      test('parses "1h30m"', () {
        final result = parser.parse('Yoga session 1h30m');
        expect(result.estimatedMinutes, equals(90));
      });

      test('parses "90 minutes"', () {
        final result = parser.parse('Deep work session 90 minutes');
        expect(result.estimatedMinutes, equals(90));
      });

      test('parses "2h"', () {
        final result = parser.parse('Focus block 2h');
        expect(result.estimatedMinutes, equals(120));
      });

      test('parses "1h 45m"', () {
        final result = parser.parse('Workshop 1h 45m');
        expect(result.estimatedMinutes, equals(105));
      });

      test('parses "45m"', () {
        final result = parser.parse('Workout 45m');
        expect(result.estimatedMinutes, equals(45));
      });

      test('returns null when no duration token is present', () {
        final result = parser.parse('Buy groceries');
        expect(result.estimatedMinutes, isNull);
      });

      test('does not treat a day number like "25th" as duration minutes', () {
        // "25th" is an ordinal date — it should not be treated as 25 minutes.
        // If a dueDate is extracted, estimatedMinutes should be null.
        final result = parser.parse('Pay rent on 25th');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(25));
        // No duration word present → estimatedMinutes should be null.
        expect(result.estimatedMinutes, isNull);
      });
    });

    // ─────────────────────────── full sentence parsing ──────────────────────
    group('full sentence parsing', () {
      test('Meeting tomorrow at 5pm', () {
        final result = parser.parse('Meeting tomorrow at 5pm');
        final tomorrow = _today().add(const Duration(days: 1));
        expect(result.title, equals('Meeting'));
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(tomorrow.day));
        expect(result.dueDate!.month, equals(tomorrow.month));
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(17));
        expect(result.dueTime!.minute, equals(0));
      });

      test('Gym every Monday at 7am', () {
        final result = parser.parse('Gym every Monday at 7am');
        expect(result.title, contains('Gym'));
        expect(result.recurrence, equals(RecurrenceType.weekly));
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(7));
        expect(result.dueTime!.minute, equals(0));
      });

      test('Pay electricity bill on 25th', () {
        final result = parser.parse('Pay electricity bill on 25th');
        expect(result.title, contains('Pay electricity bill'));
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(25));
      });

      test('Deep work session 90 min', () {
        final result = parser.parse('Deep work session 90 min');
        expect(result.title, contains('Deep work session'));
        expect(result.estimatedMinutes, equals(90));
      });

      test('empty input returns empty title', () {
        final result = parser.parse('');
        expect(result.title, equals(''));
      });

      test('whitespace-only input returns empty title', () {
        final result = parser.parse('   ');
        expect(result.title, equals(''));
      });

      test('plain text with no metadata returns original text as title', () {
        const input = 'Buy groceries';
        final result = parser.parse(input);
        expect(result.title, equals(input));
        expect(result.dueDate, isNull);
        expect(result.dueTime, isNull);
        expect(result.recurrence, isNull);
        expect(result.estimatedMinutes, isNull);
      });

      test('never throws on arbitrary input', () {
        final inputs = [
          '!@#\$%^&*()',
          '   ',
          'a' * 500,
          '123/456/789',
          'the on at for',
        ];
        for (final input in inputs) {
          expect(() => parser.parse(input), returnsNormally);
        }
      });

      test('Read book tomorrow morning', () {
        final result = parser.parse('Read book tomorrow morning');
        final tomorrow = _today().add(const Duration(days: 1));
        expect(result.title, contains('Read book'));
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(tomorrow.day));
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(9));
      });

      test('Call mom in 3 days at 6pm', () {
        final result = parser.parse('Call mom in 3 days at 6pm');
        final expected = _today().add(const Duration(days: 3));
        expect(result.title, contains('Call mom'));
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(expected.day));
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(18));
      });

      test('Exercise daily for 30 min', () {
        final result = parser.parse('Exercise daily for 30 min');
        expect(result.title, contains('Exercise'));
        expect(result.recurrence, equals(RecurrenceType.daily));
        expect(result.estimatedMinutes, equals(30));
      });

      test('Team standup daily at 9am', () {
        final result = parser.parse('Team standup daily at 9am');
        expect(result.title, contains('Team standup'));
        expect(result.recurrence, equals(RecurrenceType.daily));
        expect(result.dueTime, isNotNull);
        expect(result.dueTime!.hour, equals(9));
        expect(result.dueTime!.minute, equals(0));
      });

      test('Deep work 90 min', () {
        final result = parser.parse('Deep work 90 min');
        expect(result.title, contains('Deep work'));
        expect(result.estimatedMinutes, equals(90));
      });

      test('Pay bill on 25th', () {
        final result = parser.parse('Pay bill on 25th');
        expect(result.title, contains('Pay bill'));
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, equals(25));
      });
    });

    // ─────────────────────────── edge cases ─────────────────────────────────
    group('edge cases', () {
      test('empty string returns empty title with all null metadata', () {
        final result = parser.parse('');
        expect(result.title, equals(''));
        expect(result.dueDate, isNull);
        expect(result.dueTime, isNull);
        expect(result.recurrence, isNull);
        expect(result.estimatedMinutes, isNull);
      });

      test('whitespace-only string returns empty title', () {
        final result = parser.parse('   ');
        expect(result.title, equals(''));
      });

      test('very long input (500+ chars) does not throw', () {
        final longInput = 'Remember to check the emails ' * 20;
        expect(() => parser.parse(longInput), returnsNormally);
        final result = parser.parse(longInput);
        expect(result.title, isNotEmpty);
      });

      test('input with only special characters does not throw', () {
        expect(() => parser.parse('!@#\$%^&*()'), returnsNormally);
      });

      test('input with no metadata returns original text as title', () {
        const input = 'Buy groceries and call the bank';
        final result = parser.parse(input);
        expect(result.title, equals(input));
        expect(result.dueDate, isNull);
        expect(result.dueTime, isNull);
        expect(result.recurrence, isNull);
        expect(result.estimatedMinutes, isNull);
      });

      test('numeric-only input does not throw', () {
        expect(() => parser.parse('12345'), returnsNormally);
      });

      test('input with only prepositions/conjunctions does not crash', () {
        expect(() => parser.parse('the on at for'), returnsNormally);
      });

      test('parser never returns a null ParsedTaskInput', () {
        const inputs = ['', '   ', 'today', 'meeting at noon'];
        for (final input in inputs) {
          // Calling parse must always return a valid object (never throw).
          expect(() => parser.parse(input), returnsNormally);
          final result = parser.parse(input);
          // title is always a non-nullable String
          expect(result.title, isA<String>());
        }
      });
    });

    // ─────────────────────────── title cleaning ─────────────────────────────
    group('title cleaning', () {
      test('removes date keyword "tomorrow" from title', () {
        final result = parser.parse('Send report tomorrow');
        expect(result.title.toLowerCase(), isNot(contains('tomorrow')));
      });

      test('removes date keyword "today" from title', () {
        final result = parser.parse('Send report today');
        expect(result.title.toLowerCase(), isNot(contains('today')));
      });

      test('removes time token "5pm" from title', () {
        final result = parser.parse('Dentist at 5pm');
        expect(result.title, isNot(matches(RegExp(r'5\s*pm', caseSensitive: false))));
      });

      test('removes recurrence token "daily" from title', () {
        final result = parser.parse('Exercise daily');
        expect(result.title.toLowerCase(), isNot(contains('daily')));
      });

      test('removes duration token "30 min" from title', () {
        final result = parser.parse('Run 30 min');
        expect(result.title, isNot(matches(RegExp(r'30\s*min', caseSensitive: false))));
      });

      test('collapses extra whitespace', () {
        final result = parser.parse('Send report today at 5pm');
        // After removing "today" and "5pm", title should not have multiple spaces.
        expect(result.title, isNot(matches(RegExp(r'  +'))));
      });

      test('does not return blank title for a non-empty input', () {
        // Input with nothing but metadata — parser should fall back to original.
        final result = parser.parse('tomorrow');
        expect(result.title, isNotEmpty);
      });

      test('leading/trailing whitespace is trimmed', () {
        final result = parser.parse('  Buy milk  ');
        expect(result.title, equals(result.title.trim()));
      });

      test('title preserves case of original input', () {
        final result = parser.parse('Buy Milk');
        expect(result.title, equals('Buy Milk'));
      });

      test('never returns null title', () {
        const inputs = ['', 'today', 'at 5pm', 'every day'];
        for (final input in inputs) {
          final result = parser.parse(input);
          // title is a non-nullable String — simply accessing it should not throw.
          expect(result.title, isA<String>());
        }
      });
    });
  });
}
