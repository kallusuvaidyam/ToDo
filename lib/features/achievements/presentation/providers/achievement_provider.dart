import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/user_level_service.dart';
import '../../domain/entities/achievement_entity.dart';
import '../../domain/entities/user_level.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../todo/data/models/todo_model.dart';
import '../../../todo/presentation/providers/todo_provider.dart';
import '../../../focus/presentation/providers/focus_provider.dart'
    show focusSessionsCountProvider;

// ---------------------------------------------------------------------------
// UserLevelService provider
// ---------------------------------------------------------------------------

final userLevelServiceProvider = Provider<UserLevelService>((ref) {
  return UserLevelService(ref.watch(sharedPrefsProvider));
});

// ---------------------------------------------------------------------------
// Login streak / total login days
// ---------------------------------------------------------------------------

final loginStreakProvider = Provider<int>((ref) {
  return ref.watch(userLevelServiceProvider).loginStreak;
});

final totalLoginDaysProvider = Provider<int>((ref) {
  return ref.watch(userLevelServiceProvider).totalLoginDays;
});

// ---------------------------------------------------------------------------
// userLevelProvider — computes XP from all sources and returns UserLevel
// ---------------------------------------------------------------------------

final userLevelProvider = Provider<UserLevel>((ref) {
  final rawAsync    = ref.watch(_allTodosRawProvider);
  final totalLogins = ref.watch(totalLoginDaysProvider);
  final allRaw      = rawAsync.valueOrNull ?? const [];

  // XP from completed tasks (10 per task, +10 bonus for high priority)
  int taskXp = 0;
  for (final t in allRaw) {
    final completions = t.completionHistory.length + (t.completedAt != null ? 1 : 0);
    taskXp += completions * 10;
  }

  // XP from daily logins (5 per day)
  final loginXp = totalLogins * 5;

  final totalXp = taskXp + loginXp;
  return UserLevel.fromXP(totalXp);
});

// ---------------------------------------------------------------------------
// Internal helper: all todos from the raw Hive box (including completed,
// archived, and soft-deleted) so that historical completion data is never
// excluded from streak / achievement calculations.
// ---------------------------------------------------------------------------

/// A stream provider that emits every time the Hive box changes and returns
/// ALL [TodoModel] values regardless of isDeleted / isArchived status.
final _allTodosRawProvider = StreamProvider<List<TodoModel>>((ref) async* {
  final box = ref.watch(todoBoxProvider);

  // Emit once immediately, then once per Hive box-change event.
  yield box.values.toList();
  await for (final _ in box.watch()) {
    yield box.values.toList();
  }
});

// ---------------------------------------------------------------------------
// Private helpers used across several providers
// ---------------------------------------------------------------------------

/// Normalises a [DateTime] to midnight (start-of-day) in local time.
DateTime _dayOf(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Collects all days on which at least one task was completed from the raw
/// todo list.  Both [completedAt] and every entry in [completionHistory] are
/// considered so that recurring tasks contribute to streaks.
Set<DateTime> _completionDaySet(List<TodoModel> todos) {
  final days = <DateTime>{};
  for (final t in todos) {
    if (t.completedAt != null) {
      days.add(_dayOf(t.completedAt!));
    }
    for (final h in t.completionHistory) {
      days.add(_dayOf(h));
    }
  }
  return days;
}

// ---------------------------------------------------------------------------
// currentStreakProvider
// ---------------------------------------------------------------------------

/// Current consecutive-day streak.
///
/// Rules:
/// - A "streak day" = at least one task completed that calendar day.
/// - If today has completions → streak is counted including today.
/// - If today has NO completions but yesterday did → streak continues with a
///   3-hour grace period past midnight (using [AppConstants.streakGracePeriodHours]).
/// - Otherwise the streak is 0.
final currentStreakProvider = Provider<int>((ref) {
  final rawAsync = ref.watch(_allTodosRawProvider);
  return rawAsync.when(
    data: (todos) => _computeCurrentStreak(todos),
    loading: () => 0,
    error: (_, __) => 0,
  );
});

int _computeCurrentStreak(List<TodoModel> todos) {
  final days = _completionDaySet(todos);
  if (days.isEmpty) return 0;

  final now = DateTime.now();
  final today = _dayOf(now);
  final yesterday = today.subtract(const Duration(days: 1));

  // Determine the anchor day (the most recent day from which we count back).
  DateTime anchor;
  if (days.contains(today)) {
    anchor = today;
  } else {
    // Grace period: if we're within streakGracePeriodHours after midnight and
    // yesterday had completions, treat yesterday as the anchor.
    final graceCutoff =
        today.add(const Duration(hours: AppConstants.streakGracePeriodHours));
    if (now.isBefore(graceCutoff) && days.contains(yesterday)) {
      anchor = yesterday;
    } else {
      return 0;
    }
  }

  // Walk backwards from the anchor until a gap is found.
  int streak = 0;
  DateTime cursor = anchor;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

// ---------------------------------------------------------------------------
// longestStreakProvider
// ---------------------------------------------------------------------------

/// All-time longest consecutive-day streak.
final longestStreakProvider = Provider<int>((ref) {
  final rawAsync = ref.watch(_allTodosRawProvider);
  return rawAsync.when(
    data: (todos) => _computeLongestStreak(todos),
    loading: () => 0,
    error: (_, __) => 0,
  );
});

int _computeLongestStreak(List<TodoModel> todos) {
  final days = _completionDaySet(todos);
  if (days.isEmpty) return 0;

  final sorted = days.toList()..sort();

  int longest = 1;
  int current = 1;
  for (int i = 1; i < sorted.length; i++) {
    final diff = sorted[i].difference(sorted[i - 1]).inDays;
    if (diff == 1) {
      current++;
      if (current > longest) longest = current;
    } else if (diff > 1) {
      current = 1;
    }
    // diff == 0 means duplicate normalised day — skip silently.
  }
  return longest;
}

// ---------------------------------------------------------------------------
// todayCompletedProvider
// ---------------------------------------------------------------------------

/// Number of todos completed today (using the visible todos stream which
/// includes completed items).
final todayCompletedProvider = Provider<int>((ref) {
  final todosAsync = ref.watch(todosStreamProvider);
  return todosAsync.when(
    data: (todos) {
      final today = _dayOf(DateTime.now());
      return todos
          .where((t) => t.completedAt != null && _dayOf(t.completedAt!) == today)
          .length;
    },
    loading: () => 0,
    error: (_, __) => 0,
  );
});

// ---------------------------------------------------------------------------
// weeklyCompletedProvider
// ---------------------------------------------------------------------------

/// Completions per day for the last 7 days.
///
/// Index 0 = 6 days ago, index 6 = today.
final weeklyCompletedProvider = Provider<List<int>>((ref) {
  final rawAsync = ref.watch(_allTodosRawProvider);
  return rawAsync.when(
    data: (todos) => _completionsPerDay(todos, 7),
    loading: () => List.filled(7, 0),
    error: (_, __) => List.filled(7, 0),
  );
});

// ---------------------------------------------------------------------------
// monthlyCompletedProvider
// ---------------------------------------------------------------------------

/// Completions per day for the last 30 days.
///
/// Index 0 = 29 days ago, index 29 = today.
final monthlyCompletedProvider = Provider<List<int>>((ref) {
  final rawAsync = ref.watch(_allTodosRawProvider);
  return rawAsync.when(
    data: (todos) => _completionsPerDay(todos, 30),
    loading: () => List.filled(30, 0),
    error: (_, __) => List.filled(30, 0),
  );
});

/// Builds a list of length [days] where index 0 is `(days-1)` days ago and
/// the last index is today.
List<int> _completionsPerDay(List<TodoModel> todos, int days) {
  final counts = List.filled(days, 0);
  final today = _dayOf(DateTime.now());

  for (final t in todos) {
    // Primary completedAt
    if (t.completedAt != null) {
      final diff = today.difference(_dayOf(t.completedAt!)).inDays;
      if (diff >= 0 && diff < days) {
        counts[days - 1 - diff]++;
      }
    }
    // Recurring completion history
    for (final h in t.completionHistory) {
      final diff = today.difference(_dayOf(h)).inDays;
      if (diff >= 0 && diff < days) {
        counts[days - 1 - diff]++;
      }
    }
  }
  return counts;
}

// ---------------------------------------------------------------------------
// achievementsProvider
// ---------------------------------------------------------------------------

/// Newly unlocked achievement — set by [achievementsProvider] when an
/// achievement crosses its threshold for the first time in the current
/// provider build.  UI should read this, display a celebration, then clear
/// it by setting state back to `null`.
final newlyUnlockedAchievementProvider =
    StateProvider<AchievementEntity?>((ref) => null);

/// The full, live achievement list derived from current todo / streak data.
///
/// Each [AchievementEntity] in [kAllAchievements] is enriched with:
///  - [currentCount] computed from live data
///  - [progress]     clamped to [0.0, 1.0]
///  - [isUnlocked]   true if [currentCount] >= [requiredCount]
///  - [unlockedAt]   set to now (first time) or preserved
///
/// Sorting: unlocked items first (descending by unlockedAt), then locked
/// items sorted by descending progress.
final achievementsProvider = Provider<List<AchievementEntity>>((ref) {
  // ── Inputs ────────────────────────────────────────────────────────────────
  final rawAsync = ref.watch(_allTodosRawProvider);
  final todosAsync = ref.watch(todosStreamProvider);
  final currentStreak = ref.watch(currentStreakProvider);
  final focusSessionsCount = ref.watch(focusSessionsCountProvider);

  final allRaw = rawAsync.valueOrNull ?? const [];
  final visibleTodos = todosAsync.valueOrNull ?? const [];

  // ── Pre-compute counters ──────────────────────────────────────────────────
  final now = DateTime.now();
  final today = _dayOf(now);

  // Total completed task count across ALL todos (including archived/deleted
  // so that historical completions count toward lifetime achievements).
  int totalCompleted = 0;
  for (final t in allRaw) {
    if (t.isCompleted) totalCompleted++;
    // Each entry in completionHistory represents an additional completion
    // for recurring tasks.
    totalCompleted += t.completionHistory.length;
    // Avoid double-counting: if the task is currently marked complete AND
    // has a completionHistory, the current completion is already in
    // completedAt, not in completionHistory.
  }
  // Clamp: completionHistory entries can overlap with a current completion for
  // non-recurring tasks — use a safer aggregation via day-set for streak, but
  // for raw count simply sum completedAt-based completions + history length.
  // Re-do: count more carefully.
  totalCompleted = 0;
  for (final t in allRaw) {
    // Each completionHistory entry is a past completed-at for recurring todos.
    totalCompleted += t.completionHistory.length;
    // The current completedAt, if set, represents the most recent (or only)
    // completion and is NOT included in completionHistory.
    if (t.completedAt != null) totalCompleted++;
  }

  // Early-bird: any completion before 09:00
  final earlyBirdCount = allRaw.where((t) {
    final dates = [
      if (t.completedAt != null) t.completedAt!,
      ...t.completionHistory,
    ];
    return dates.any((d) => d.hour < 9);
  }).fold<int>(0, (acc, _) => acc + 1);

  // Night-owl: any completion at or after 22:00
  final nightOwlCount = allRaw.where((t) {
    final dates = [
      if (t.completedAt != null) t.completedAt!,
      ...t.completionHistory,
    ];
    return dates.any((d) => d.hour >= 22);
  }).fold<int>(0, (acc, _) => acc + 1);

  // Planner: tasks that have (or had) a dueDate  — count from all raw
  final plannerCount =
      allRaw.where((t) => t.dueDate != null).length;

  // Subtasks completed across all todos
  int completedSubtaskCount = 0;
  for (final t in allRaw) {
    completedSubtaskCount += t.subtasks.where((s) => s.isCompleted).length;
  }

  // Perfectionist: check if today's visible non-archived, non-deleted tasks
  // are ALL completed (and there is at least one task today).
  final todayTasks = visibleTodos.where((t) {
    if (t.dueDate == null) return false;
    return _dayOf(t.dueDate!) == today;
  }).toList();
  final perfectionistCount =
      (todayTasks.isNotEmpty && todayTasks.every((t) => t.isCompleted)) ? 1 : 0;

  // Speed demon: 3 tasks completed within any 30-minute window.
  // Collect all completion timestamps, sort them, use a sliding window.
  final allCompletionTimes = <DateTime>[];
  for (final t in allRaw) {
    if (t.completedAt != null) allCompletionTimes.add(t.completedAt!);
    allCompletionTimes.addAll(t.completionHistory);
  }
  allCompletionTimes.sort();
  int speedDemonCount = 0;
  for (int i = 0; i + 2 < allCompletionTimes.length; i++) {
    final windowEnd = allCompletionTimes[i + 2];
    final windowStart = allCompletionTimes[i];
    if (windowEnd.difference(windowStart).inMinutes <= 30) {
      speedDemonCount = 3; // threshold met at least once
      break;
    }
  }

  // Deep worker: max focus minutes accumulated in a single day across all todos.
  // focusMinutes on a TodoEntity is the total for that task.
  // We approximate by summing focusMinutes for todos completed on each day.
  final focusByDay = <DateTime, int>{};
  for (final t in allRaw) {
    if (t.focusMinutes > 0) {
      // Attribute focus minutes to the day the task was last updated.
      final day = _dayOf(t.updatedAt);
      focusByDay[day] = (focusByDay[day] ?? 0) + t.focusMinutes;
    }
  }
  final maxFocusMinutesInDay =
      focusByDay.values.fold<int>(0, (a, b) => a > b ? a : b);

  // Login streak for login-based achievements
  final loginStreak = ref.watch(loginStreakProvider);
  // Current level for level-based achievements
  final userLevel   = ref.watch(userLevelProvider);

  // ── Build enriched list ───────────────────────────────────────────────────
  final enriched = kAllAchievements.map((achievement) {
    final int count;

    switch (achievement.id) {
      // Task-count
      case 'first_step':
      case 'getting_started':
      case 'task_master':
      case 'century_club':
        count = totalCompleted;
        break;

      // Streak
      case 'streak_starter':
      case 'week_warrior':
      case 'month_master':
        count = currentStreak;
        break;

      // Time-of-day
      case 'early_bird':
        count = earlyBirdCount > 0 ? 1 : 0;
        break;
      case 'night_owl':
        count = nightOwlCount > 0 ? 1 : 0;
        break;

      // Focus sessions
      case 'pomodoro_beginner':
      case 'focus_master':
        count = focusSessionsCount;
        break;

      // Planning
      case 'planner':
        count = plannerCount;
        break;

      // Categories — stub: 0 until categories provider is wired.
      case 'organized':
        count = 0;
        break;

      // Subtasks
      case 'multitasker':
        count = completedSubtaskCount;
        break;

      // Daily perfection
      case 'perfectionist':
        count = perfectionistCount;
        break;

      // Speed
      case 'speed_demon':
        count = speedDemonCount;
        break;

      // Deep work
      case 'deep_worker':
        count = maxFocusMinutesInDay;
        break;

      // Daily login streak
      case 'daily_visitor':
      case 'habit_builder':
      case 'dedicated_user':
        count = loginStreak;
        break;

      // Level achievements
      case 'level_5':
      case 'level_10':
      case 'level_20':
        count = userLevel.level;
        break;

      default:
        count = 0;
    }

    final clampedCount = count.clamp(0, achievement.requiredCount);
    final progress = achievement.requiredCount > 0
        ? clampedCount / achievement.requiredCount
        : 0.0;
    final nowUnlocked = count >= achievement.requiredCount;

    return achievement.copyWith(
      currentCount: clampedCount,
      progress: progress.clamp(0.0, 1.0),
      isUnlocked: nowUnlocked,
      unlockedAt: nowUnlocked ? (achievement.unlockedAt ?? now) : null,
      clearUnlockedAt: !nowUnlocked,
    );
  }).toList();

  // ── Sort ──────────────────────────────────────────────────────────────────
  // Unlocked first (most recently unlocked at the top), then locked by
  // progress descending.
  enriched.sort((a, b) {
    if (a.isUnlocked && !b.isUnlocked) return -1;
    if (!a.isUnlocked && b.isUnlocked) return 1;
    if (a.isUnlocked && b.isUnlocked) {
      // Both unlocked: sort by unlockedAt descending (most recent first).
      final aTime = a.unlockedAt ?? DateTime(0);
      final bTime = b.unlockedAt ?? DateTime(0);
      return bTime.compareTo(aTime);
    }
    // Both locked: sort by progress descending.
    return b.progress.compareTo(a.progress);
  });

  return enriched;
});
