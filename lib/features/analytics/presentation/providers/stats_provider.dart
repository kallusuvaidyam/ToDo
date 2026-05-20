import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../achievements/domain/entities/achievement_entity.dart';
import '../../../achievements/presentation/providers/achievement_provider.dart';

// Re-export streak/weekly/monthly/today providers so the stats screen only
// needs one import.
export '../../../achievements/presentation/providers/achievement_provider.dart'
    show
        currentStreakProvider,
        longestStreakProvider,
        todayCompletedProvider,
        weeklyCompletedProvider,
        monthlyCompletedProvider;

// Re-export focus minutes from the real focus provider.
export '../../../focus/presentation/providers/focus_provider.dart'
    show todayFocusMinutesProvider;

/// Lifetime completed task count.
///
/// The achievement provider clamps currentCount to requiredCount, so the best
/// approximation for "total done" without re-querying Hive directly is to read
/// the century_club entry (cap 100).  For counts below 100 we fall back to
/// task_master (cap 25) for finer granularity.  This is display-only.
final totalCompletedProvider = Provider<int>((ref) {
  final achievements = ref.watch(achievementsProvider);
  if (achievements.isEmpty) return 0;

  AchievementEntity? find(String id) {
    try {
      return achievements.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  final centuryClub = find('century_club');
  if (centuryClub != null && centuryClub.currentCount > 0) {
    return centuryClub.currentCount;
  }
  final taskMaster = find('task_master');
  if (taskMaster != null && taskMaster.currentCount > 0) {
    return taskMaster.currentCount;
  }
  final gettingStarted = find('getting_started');
  return gettingStarted?.currentCount ?? 0;
});
