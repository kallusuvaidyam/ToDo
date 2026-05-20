import 'package:flutter/material.dart';

import '../../features/todo/domain/entities/task_priority.dart';

/// Holds structured data extracted from a natural-language task input string.
/// Every field except [title] may be null when the parser cannot confidently
/// detect a value.
class ParsedTaskInput {
  final String title;
  final DateTime? dueDate;
  final TimeOfDay? dueTime;
  final RecurrenceType? recurrence;

  /// Duration in minutes extracted from phrases like "30 min", "2 hours",
  /// "1h30m".
  final int? estimatedMinutes;

  const ParsedTaskInput({
    required this.title,
    this.dueDate,
    this.dueTime,
    this.recurrence,
    this.estimatedMinutes,
  });

  @override
  String toString() =>
      'ParsedTaskInput(title: $title, dueDate: $dueDate, '
      'dueTime: $dueTime, recurrence: $recurrence, '
      'estimatedMinutes: $estimatedMinutes)';
}

/// A purely rule-based (no network, no ML) natural-language parser that
/// extracts task metadata from a free-form input string.
///
/// All parsing is case-insensitive and forgiving — it never throws.
class NlpParserService {
  NlpParserService._();
  static final NlpParserService instance = NlpParserService._();

  // ─────────────────────────── Public API ────────────────────────────────

  /// Primary entry-point.  Returns a [ParsedTaskInput] where [title] is always
  /// non-null and non-empty.
  ParsedTaskInput parse(String input) {
    if (input.trim().isEmpty) {
      return const ParsedTaskInput(title: '');
    }

    try {
      final lower = input.toLowerCase();

      final recurrence = _extractRecurrence(lower);
      final dueDate = _extractDate(lower);
      final dueTime = _extractTime(lower);
      final estimatedMinutes = _extractDuration(lower);

      final title = _cleanTitle(
        input,
        dueDate: dueDate,
        dueTime: dueTime,
        recurrence: recurrence,
        estimatedMinutes: estimatedMinutes,
      );

      return ParsedTaskInput(
        title: title.isEmpty ? input.trim() : title,
        dueDate: dueDate,
        dueTime: dueTime,
        recurrence: recurrence,
        estimatedMinutes: estimatedMinutes,
      );
    } catch (_) {
      // Fallback: return original text as title with no metadata.
      return ParsedTaskInput(title: input.trim());
    }
  }

  // ─────────────────────────── Date Extraction ───────────────────────────

  /// Extracts a [DateTime] (date portion only, time set to midnight) from
  /// [input] (already lower-cased).
  DateTime? _extractDate(String input) {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // ── Relative keywords ──────────────────────────────────────────────
      if (_has(input, r'\btoday\b')) return today;
      if (_has(input, r'\btomorrow\b')) return today.add(const Duration(days: 1));
      if (_has(input, r'\byesterday\b')) {
        return today.subtract(const Duration(days: 1));
      }

      // ── "next week" / "next month" ─────────────────────────────────────
      if (_has(input, r'\bnext\s+week\b')) {
        return today.add(const Duration(days: 7));
      }
      if (_has(input, r'\bnext\s+month\b')) {
        return DateTime(now.year, now.month + 1, now.day);
      }

      // ── "next <dayname>" or bare "<dayname>" ───────────────────────────
      final nextDayMatch = RegExp(
        r'\bnext\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (nextDayMatch != null) {
        final targetWeekday = _weekdayNumber(nextDayMatch.group(1)!);
        return _nextWeekdayAfter(today, targetWeekday, forceNext: true);
      }

      final dayNameMatch = RegExp(
        r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (dayNameMatch != null) {
        final targetWeekday = _weekdayNumber(dayNameMatch.group(1)!);
        return _nextWeekdayAfter(today, targetWeekday, forceNext: false);
      }

      // ── "in N days / weeks / months" ──────────────────────────────────
      final inRelMatch = RegExp(
        r'\bin\s+(\d+)\s+(day|days|week|weeks|month|months)\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (inRelMatch != null) {
        final n = int.parse(inRelMatch.group(1)!);
        final unit = inRelMatch.group(2)!;
        if (unit.startsWith('day')) return today.add(Duration(days: n));
        if (unit.startsWith('week')) return today.add(Duration(days: n * 7));
        if (unit.startsWith('month')) {
          return DateTime(now.year, now.month + n, now.day);
        }
      }

      // ── Ordinal "on the 25th" / "every 25th" / bare "25th" ────────────
      final ordinalMatch = RegExp(
        r'\b(\d{1,2})(st|nd|rd|th)\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (ordinalMatch != null) {
        final day = int.parse(ordinalMatch.group(1)!);
        if (day >= 1 && day <= 31) {
          // Skip if this looks like it is part of a recurrence phrase
          // (e.g. "every 25th" → handled in recurrence, but we still extract
          // the date — the caller decides what to do with both).
          final candidate = DateTime(now.year, now.month, day);
          if (candidate.isBefore(today)) {
            // Roll to next month.
            return DateTime(now.year, now.month + 1, day);
          }
          return candidate;
        }
      }

      // ── Named month + day: "jan 15", "january 15", "15 jan", "15 january"
      final namedMonthDate = _parseNamedMonthDate(input, today);
      if (namedMonthDate != null) return namedMonthDate;

      // ── Numeric: "01/15" or "15/01" ────────────────────────────────────
      final numericDate = _parseNumericDate(input, today);
      if (numericDate != null) return numericDate;
    } catch (_) {}
    return null;
  }

  // ─────────────────────────── Time Extraction ───────────────────────────

  /// Extracts a [TimeOfDay] from [input] (already lower-cased).
  TimeOfDay? _extractTime(String input) {
    try {
      // ── Named periods ──────────────────────────────────────────────────
      if (_has(input, r'\bnoon\b')) return const TimeOfDay(hour: 12, minute: 0);
      if (_has(input, r'\bmidnight\b')) return const TimeOfDay(hour: 0, minute: 0);
      if (_has(input, r'\bmorning\b') && !_hasExplicitTime(input)) {
        return const TimeOfDay(hour: 9, minute: 0);
      }
      if (_has(input, r'\bafternoon\b') && !_hasExplicitTime(input)) {
        return const TimeOfDay(hour: 14, minute: 0);
      }
      if (_has(input, r'\bevening\b') && !_hasExplicitTime(input)) {
        return const TimeOfDay(hour: 18, minute: 0);
      }
      if (_has(input, r'\bnight\b') && !_hasExplicitTime(input)) {
        return const TimeOfDay(hour: 21, minute: 0);
      }

      // ── "5:30pm", "5:30 pm", "5pm", "5 pm" ───────────────────────────
      final amPmMatch = RegExp(
        r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (amPmMatch != null) {
        var hour = int.parse(amPmMatch.group(1)!);
        final minute = int.parse(amPmMatch.group(2) ?? '0');
        final period = amPmMatch.group(3)!.toLowerCase();
        if (period == 'pm' && hour != 12) hour += 12;
        if (period == 'am' && hour == 12) hour = 0;
        if (hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
          return TimeOfDay(hour: hour, minute: minute);
        }
      }

      // ── 24-hour "17:30" ───────────────────────────────────────────────
      final h24Match = RegExp(
        r'\b([01]?\d|2[0-3]):([0-5]\d)\b',
      ).firstMatch(input);
      if (h24Match != null) {
        final hour = int.parse(h24Match.group(1)!);
        final minute = int.parse(h24Match.group(2)!);
        return TimeOfDay(hour: hour, minute: minute);
      }
    } catch (_) {}
    return null;
  }

  // ──────────────────────── Recurrence Extraction ────────────────────────

  /// Extracts a [RecurrenceType] from [input] (already lower-cased).
  RecurrenceType? _extractRecurrence(String input) {
    try {
      // ── Yearly ────────────────────────────────────────────────────────
      if (_has(input, r'\b(every\s+year|yearly|annually)\b')) {
        return RecurrenceType.yearly;
      }

      // ── Monthly ───────────────────────────────────────────────────────
      if (_has(input, r'\b(every\s+month|monthly|every\s+\d{1,2}(st|nd|rd|th))\b')) {
        return RecurrenceType.monthly;
      }

      // ── Weekly ────────────────────────────────────────────────────────
      if (_has(
        input,
        r'\b(every\s+week|weekly|every\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday))\b',
      )) {
        return RecurrenceType.weekly;
      }

      // ── Daily ─────────────────────────────────────────────────────────
      if (_has(input, r'\b(every\s+day|daily)\b')) {
        return RecurrenceType.daily;
      }
    } catch (_) {}
    return null;
  }

  // ──────────────────────── Duration Extraction ──────────────────────────

  /// Extracts duration in minutes from phrases like "30 min", "2 hours",
  /// "1h30m", "90 minutes".
  int? _extractDuration(String input) {
    try {
      // ── "1h30m" / "1h 30m" / "2h" ────────────────────────────────────
      final hAndMMatch = RegExp(
        r'\b(\d+)\s*h(?:rs?|ours?)?\s*(\d+)\s*m(?:in(?:utes?)?)?\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (hAndMMatch != null) {
        final hours = int.parse(hAndMMatch.group(1)!);
        final mins = int.parse(hAndMMatch.group(2)!);
        return hours * 60 + mins;
      }

      // ── "2h" / "2hrs" / "2 hours" ─────────────────────────────────────
      final hoursOnlyMatch = RegExp(
        r'\b(\d+)\s*(?:h(?:rs?|ours?)?)\b',
        caseSensitive: false,
      ).firstMatch(input);
      if (hoursOnlyMatch != null) {
        return int.parse(hoursOnlyMatch.group(1)!) * 60;
      }

      // ── "30 min" / "30 minutes" / "30m" ──────────────────────────────
      final minsOnlyMatch = RegExp(
        r'\b(\d+)\s*(?:m(?:in(?:utes?)?)?\b)',
        caseSensitive: false,
      ).firstMatch(input);
      if (minsOnlyMatch != null) {
        final mins = int.parse(minsOnlyMatch.group(1)!);
        // Sanity check: ignore values that look like dates (e.g. "25th")
        if (mins > 0 && mins <= 1440) return mins;
      }
    } catch (_) {}
    return null;
  }

  // ──────────────────────── Title Cleaning ───────────────────────────────

  /// Removes date, time, recurrence and duration tokens from [input],
  /// returning a cleaned title string.
  String _cleanTitle(
    String input, {
    required DateTime? dueDate,
    required TimeOfDay? dueTime,
    required RecurrenceType? recurrence,
    required int? estimatedMinutes,
  }) {
    String s = input;

    // ── Strip recurrence phrases ───────────────────────────────────────
    if (recurrence != null) {
      s = s.replaceAll(
        RegExp(
          r'\b(every\s+(day|week|month|year|monday|tuesday|wednesday|thursday|friday|saturday|sunday|\d{1,2}(?:st|nd|rd|th))|daily|weekly|monthly|yearly|annually)\b',
          caseSensitive: false,
        ),
        ' ',
      );
    }

    // ── Strip time phrases ────────────────────────────────────────────
    if (dueTime != null) {
      s = s.replaceAll(
        RegExp(
          r'\b(?:at\s+)?(?:\d{1,2}(?::\d{2})?\s*(?:am|pm)|(?:[01]?\d|2[0-3]):\d{2}|noon|midnight|morning|afternoon|evening|night)\b',
          caseSensitive: false,
        ),
        ' ',
      );
    }

    // ── Strip date phrases ────────────────────────────────────────────
    if (dueDate != null) {
      // Relative keyword dates
      s = s.replaceAll(
        RegExp(r'\b(today|tomorrow|yesterday)\b', caseSensitive: false),
        ' ',
      );
      // "next week" / "next month"
      s = s.replaceAll(
        RegExp(r'\bnext\s+(week|month)\b', caseSensitive: false),
        ' ',
      );
      // "next <dayname>" / bare day name
      s = s.replaceAll(
        RegExp(
          r'\bnext\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
          caseSensitive: false,
        ),
        ' ',
      );
      s = s.replaceAll(
        RegExp(
          r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
          caseSensitive: false,
        ),
        ' ',
      );
      // "in N days/weeks/months"
      s = s.replaceAll(
        RegExp(
          r'\bin\s+\d+\s+(day|days|week|weeks|month|months)\b',
          caseSensitive: false,
        ),
        ' ',
      );
      // ordinal "25th" — only strip when not part of a duration
      s = s.replaceAll(
        RegExp(r'\bon\s+\d{1,2}(?:st|nd|rd|th)\b', caseSensitive: false),
        ' ',
      );
      s = s.replaceAll(
        RegExp(r'\b\d{1,2}(?:st|nd|rd|th)\b', caseSensitive: false),
        ' ',
      );
      // Named month: "jan 15", "15 january", etc.
      s = s.replaceAll(
        RegExp(
          r'\b(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?|aug(?:ust)?|sep(?:tember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\s+\d{1,2}\b',
          caseSensitive: false,
        ),
        ' ',
      );
      s = s.replaceAll(
        RegExp(
          r'\b\d{1,2}\s+(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?|aug(?:ust)?|sep(?:tember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\b',
          caseSensitive: false,
        ),
        ' ',
      );
      // Numeric "01/15"
      s = s.replaceAll(RegExp(r'\b\d{1,2}/\d{1,2}\b'), ' ');
    }

    // ── Strip duration phrases ─────────────────────────────────────────
    if (estimatedMinutes != null) {
      s = s.replaceAll(
        RegExp(
          r'\b\d+\s*h(?:rs?|ours?)?\s*\d+\s*m(?:in(?:utes?)?)?\b',
          caseSensitive: false,
        ),
        ' ',
      );
      s = s.replaceAll(
        RegExp(r'\b\d+\s*h(?:rs?|ours?)?\b', caseSensitive: false),
        ' ',
      );
      s = s.replaceAll(
        RegExp(r'\b\d+\s*m(?:in(?:utes?)?)?\b', caseSensitive: false),
        ' ',
      );
    }

    // ── Strip dangling prepositions / conjunctions at boundaries ──────
    s = s.replaceAll(
      RegExp(r'\b(at|on|by|for|due|in|the)\s*$', caseSensitive: false),
      '',
    );
    s = s.replaceAll(
      RegExp(r'^\s*(at|on|by|for|due|in|the)\b', caseSensitive: false),
      '',
    );

    // ── Collapse whitespace and punctuation artifacts ──────────────────
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    // Remove trailing commas, dashes, colons
    s = s.replaceAll(RegExp(r'[,\-:]+$'), '').trim();
    s = s.replaceAll(RegExp(r'^[,\-:]+'), '').trim();

    return s.isEmpty ? input.trim() : s;
  }

  // ──────────────────────── Private Helpers ──────────────────────────────

  /// Returns true when [input] contains a match for [pattern].
  bool _has(String input, String pattern) =>
      RegExp(pattern, caseSensitive: false).hasMatch(input);

  /// Returns true when [input] contains an explicit time token (h:mm or am/pm).
  bool _hasExplicitTime(String input) => RegExp(
        r'\b\d{1,2}(?::\d{2})?\s*(?:am|pm)|(?:[01]?\d|2[0-3]):\d{2}\b',
        caseSensitive: false,
      ).hasMatch(input);

  /// Maps a weekday name to [DateTime.weekday] constants (Monday=1 … Sunday=7).
  int _weekdayNumber(String name) {
    const map = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    return map[name.toLowerCase()] ?? DateTime.monday;
  }

  /// Returns the next [DateTime] on weekday [target] at or after [from].
  /// When [forceNext] is true it always returns a date *after* [from] (used
  /// for "next monday").
  DateTime _nextWeekdayAfter(
    DateTime from,
    int target, {
    bool forceNext = false,
  }) {
    var daysAhead = target - from.weekday;
    if (daysAhead < 0 || (daysAhead == 0 && forceNext)) {
      daysAhead += 7;
    }
    return from.add(Duration(days: daysAhead));
  }

  /// Parses dates like "jan 15", "january 15", "15 jan", "15 january".
  DateTime? _parseNamedMonthDate(String input, DateTime today) {
    const monthMap = {
      'jan': 1, 'january': 1,
      'feb': 2, 'february': 2,
      'mar': 3, 'march': 3,
      'apr': 4, 'april': 4,
      'may': 5,
      'jun': 6, 'june': 6,
      'jul': 7, 'july': 7,
      'aug': 8, 'august': 8,
      'sep': 9, 'september': 9,
      'oct': 10, 'october': 10,
      'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };

    final monthNames = monthMap.keys.join('|');

    // "jan 15"
    var m = RegExp(
      r'\b(' + monthNames + r')\s+(\d{1,2})\b',
      caseSensitive: false,
    ).firstMatch(input);
    if (m != null) {
      final month = monthMap[m.group(1)!.toLowerCase()];
      final day = int.parse(m.group(2)!);
      if (month != null && day >= 1 && day <= 31) {
        var candidate = DateTime(today.year, month, day);
        if (candidate.isBefore(today)) {
          candidate = DateTime(today.year + 1, month, day);
        }
        return candidate;
      }
    }

    // "15 jan"
    m = RegExp(
      r'\b(\d{1,2})\s+(' + monthNames + r')\b',
      caseSensitive: false,
    ).firstMatch(input);
    if (m != null) {
      final day = int.parse(m.group(1)!);
      final month = monthMap[m.group(2)!.toLowerCase()];
      if (month != null && day >= 1 && day <= 31) {
        var candidate = DateTime(today.year, month, day);
        if (candidate.isBefore(today)) {
          candidate = DateTime(today.year + 1, month, day);
        }
        return candidate;
      }
    }

    return null;
  }

  /// Parses numeric dates like "01/15" or "15/01".
  /// Uses a heuristic: if the first number is > 12 it must be a day; otherwise
  /// assumes MM/DD (common US/international format inside apps).
  DateTime? _parseNumericDate(String input, DateTime today) {
    final m = RegExp(r'\b(\d{1,2})/(\d{1,2})\b').firstMatch(input);
    if (m == null) return null;

    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(2)!);

    int month, day;
    if (a > 12) {
      // a must be the day
      day = a;
      month = b;
    } else {
      // assume MM/DD
      month = a;
      day = b;
    }

    if (month < 1 || month > 12 || day < 1 || day > 31) return null;

    var candidate = DateTime(today.year, month, day);
    if (candidate.isBefore(today)) {
      candidate = DateTime(today.year + 1, month, day);
    }
    return candidate;
  }
}
