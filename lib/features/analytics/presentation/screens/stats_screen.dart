import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../achievements/domain/entities/achievement_entity.dart';
import '../../../achievements/presentation/providers/achievement_provider.dart';
import '../providers/stats_provider.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentStreak = ref.watch(currentStreakProvider);
    final longestStreak = ref.watch(longestStreakProvider);
    final weeklyData = ref.watch(weeklyCompletedProvider);
    final monthlyData = ref.watch(monthlyCompletedProvider);
    final todayCompleted = ref.watch(todayCompletedProvider);
    final totalCompleted = ref.watch(totalCompletedProvider);
    final focusMinutes = ref.watch(todayFocusMinutesProvider);
    final achievements = ref.watch(achievementsProvider);

    final unlockedAchievements =
        achievements.where((a) => a.isUnlocked).take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── App Bar ─────────────────────────────────────────────────────
            SliverAppBar(
              floating: true,
              snap: true,
              automaticallyImplyLeading: false,
              titleSpacing: AppSpacing.lg,
              title: Text(
                'My Progress',
                style: context.text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.huge * 1.5,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Streak Section ───────────────────────────────────────
                  _StreakCard(
                    currentStreak: currentStreak,
                    longestStreak: longestStreak,
                  ),
                  AppSpacing.vLg,

                  // ── This Week ────────────────────────────────────────────
                  _WeeklyRow(weeklyData: weeklyData),
                  AppSpacing.vLg,

                  // ── Last 30 Days Bar Chart ───────────────────────────────
                  _MonthlyChart(monthlyData: monthlyData),
                  AppSpacing.vLg,

                  // ── Quick Stats Row ──────────────────────────────────────
                  _QuickStatsRow(
                    totalCompleted: totalCompleted,
                    todayCompleted: todayCompleted,
                    focusMinutes: focusMinutes,
                  ),
                  AppSpacing.vLg,

                  // ── Focus Sessions ───────────────────────────────────────
                  _FocusTodayCard(focusMinutes: focusMinutes),
                  AppSpacing.vLg,

                  // ── Recent Achievements ───────────────────────────────────
                  _RecentAchievements(
                    achievements: unlockedAchievements,
                    onSeeAll: () => context.push('/achievements'),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Streak Card
// ---------------------------------------------------------------------------

class _StreakCard extends StatelessWidget {
  final int currentStreak;
  final int longestStreak;

  const _StreakCard({
    required this.currentStreak,
    required this.longestStreak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF6B00).withValues(alpha: 0.12),
            const Color(0xFFFFB300).withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.brXl,
        border: Border.all(
          color: const Color(0xFFFF6B00).withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          // Flame + streak number
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 40)),
                    AppSpacing.hSm,
                    Text(
                      '$currentStreak',
                      style: context.text.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFFF6B00),
                        height: 1,
                      ),
                    ),
                  ],
                ),
                AppSpacing.vXs,
                Text(
                  'day streak',
                  style: context.text.titleMedium?.copyWith(
                    color: context.colors.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          // Best streak
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('🏆', style: TextStyle(fontSize: 28)),
              AppSpacing.vXxs,
              Text(
                'Best: $longestStreak days',
                style: context.text.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.colors.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Weekly Row
// ---------------------------------------------------------------------------

class _WeeklyRow extends StatelessWidget {
  final List<int> weeklyData;

  const _WeeklyRow({required this.weeklyData});

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // weekday: Monday=1 ... Sunday=7.  Index in weeklyData: 0=6 days ago, 6=today.
    // todayIndex = 6 always (last element).
    const todayIndex = 6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'This Week',
          style: context.text.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        AppSpacing.vMd,
        Row(
          children: List.generate(7, (i) {
            final count = weeklyData.length > i ? weeklyData[i] : 0;
            final isToday = i == todayIndex;
            final isPast = i < todayIndex;
            final hasDone = count > 0;

            return Expanded(
              child: Column(
                children: [
                  // Day label: compute from today backwards
                  Text(
                    _dayLabels[(now.weekday - 1 - (todayIndex - i) + 7) % 7],
                    style: context.text.labelSmall?.copyWith(
                      color: isToday
                          ? context.colors.primary
                          : context.colors.onSurface.withValues(alpha: 0.5),
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  AppSpacing.vXs,
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isToday
                          ? context.colors.primary
                          : hasDone
                              ? context.colors.primary.withValues(alpha: 0.18)
                              : context.colors.surfaceContainerHighest
                                  .withValues(alpha: 0.6),
                      borderRadius: AppRadius.brMd,
                      border: isToday
                          ? null
                          : Border.all(
                              color: hasDone
                                  ? context.colors.primary
                                      .withValues(alpha: 0.35)
                                  : context.colors.outline
                                      .withValues(alpha: 0.4),
                              width: 1,
                            ),
                    ),
                    child: Center(
                      child: isPast || isToday
                          ? hasDone
                              ? Text(
                                  '$count',
                                  style: context.text.labelMedium?.copyWith(
                                    color: isToday
                                        ? context.colors.onPrimary
                                        : context.colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : Icon(
                                  Icons.remove,
                                  size: 14,
                                  color: context.colors.onSurface
                                      .withValues(alpha: 0.3),
                                )
                          : null,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Monthly Bar Chart
// ---------------------------------------------------------------------------

class _MonthlyChart extends StatelessWidget {
  final List<int> monthlyData;

  const _MonthlyChart({required this.monthlyData});

  @override
  Widget build(BuildContext context) {
    final maxY = monthlyData.isEmpty
        ? 5.0
        : (monthlyData.reduce((a, b) => a > b ? a : b)).toDouble().clamp(
              1.0,
              double.infinity,
            ) *
            1.25;

    final today = DateTime.now();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brXl,
        side: BorderSide(
          color: context.colors.outline.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 30 Days',
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            AppSpacing.vLg,
            SizedBox(
              height: 140,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) =>
                          context.colors.surfaceContainerHighest,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.toInt()} done',
                          context.text.labelSmall!.copyWith(
                            color: context.colors.onSurface,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          // Show label every 5 days (idx 0, 4, 9, 14, 19, 24, 29)
                          if (idx % 5 != 0 && idx != 29) {
                            return const SizedBox.shrink();
                          }
                          final daysAgo = 29 - idx;
                          final date = today.subtract(
                            Duration(days: daysAgo),
                          );
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${date.day}',
                              style: context.text.labelSmall?.copyWith(
                                color: context.colors.onSurface
                                    .withValues(alpha: 0.5),
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color:
                          context.colors.outline.withValues(alpha: 0.15),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(monthlyData.length, (i) {
                    final count = monthlyData[i].toDouble();
                    final isToday = i == monthlyData.length - 1;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: count,
                          width: 6,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                          gradient: isToday
                              ? LinearGradient(
                                  colors: [
                                    context.colors.primary,
                                    context.colors.tertiary,
                                  ],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                )
                              : LinearGradient(
                                  colors: [
                                    context.colors.primary
                                        .withValues(alpha: 0.5),
                                    context.colors.primary
                                        .withValues(alpha: 0.8),
                                  ],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick Stats Row
// ---------------------------------------------------------------------------

class _QuickStatsRow extends StatelessWidget {
  final int totalCompleted;
  final int todayCompleted;
  final int focusMinutes;

  const _QuickStatsRow({
    required this.totalCompleted,
    required this.todayCompleted,
    required this.focusMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MiniStatCard(
          label: 'Total Done',
          value: '$totalCompleted',
          icon: Icons.check_circle_outline_rounded,
          color: AppColors.priorityLow,
        ),
        AppSpacing.hSm,
        _MiniStatCard(
          label: 'Today',
          value: '$todayCompleted',
          icon: Icons.today_rounded,
          color: context.colors.primary,
        ),
        AppSpacing.hSm,
        _MiniStatCard(
          label: 'Focus min',
          value: '$focusMinutes',
          icon: Icons.timer_outlined,
          color: Colors.teal.shade400,
        ),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: AppRadius.brLg,
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            AppSpacing.vXs,
            Text(
              value,
              style: context.text.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: context.text.labelSmall?.copyWith(
                color: context.colors.onSurface.withValues(alpha: 0.65),
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Focus Today Card
// ---------------------------------------------------------------------------

class _FocusTodayCard extends StatelessWidget {
  final int focusMinutes;

  const _FocusTodayCard({required this.focusMinutes});

  static const int _dailyGoalMinutes = 120;

  @override
  Widget build(BuildContext context) {
    final progress = (focusMinutes / _dailyGoalMinutes).clamp(0.0, 1.0);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brXl,
        side: BorderSide(
          color: context.colors.outline.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Focus Today',
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            AppSpacing.vXl,
            Row(
              children: [
                // Circular progress
                SizedBox(
                  width: 88,
                  height: 88,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 8,
                        backgroundColor: Colors.teal.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.teal.shade400,
                        ),
                        strokeCap: StrokeCap.round,
                      ),
                      Center(
                        child: Text(
                          '${(progress * 100).toInt()}%',
                          style: context.text.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.teal.shade400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.hXl,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$focusMinutes / $_dailyGoalMinutes min',
                        style: context.text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.teal.shade400,
                        ),
                      ),
                      AppSpacing.vXs,
                      Text(
                        focusMinutes >= _dailyGoalMinutes
                            ? 'Daily goal reached! 🎉'
                            : '${_dailyGoalMinutes - focusMinutes} min to daily goal',
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                      AppSpacing.vMd,
                      ClipRRect(
                        borderRadius: AppRadius.brPill,
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor:
                              Colors.teal.withValues(alpha: 0.15),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.teal.shade400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Recent Achievements
// ---------------------------------------------------------------------------

class _RecentAchievements extends StatelessWidget {
  final List<AchievementEntity> achievements;
  final VoidCallback onSeeAll;

  const _RecentAchievements({
    required this.achievements,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Recent Achievements',
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('See all →'),
            ),
          ],
        ),
        AppSpacing.vSm,
        if (achievements.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(
              child: Text(
                'Complete tasks to earn achievements',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final a in achievements)
                Chip(
                  label: Text(
                    '${a.emoji} ${a.title}',
                    style: context.text.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor:
                      a.tierColor.withValues(alpha: 0.12),
                  side: BorderSide(
                    color: a.tierColor.withValues(alpha: 0.35),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
