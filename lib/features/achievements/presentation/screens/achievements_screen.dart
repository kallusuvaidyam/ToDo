import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/achievement_entity.dart';
import '../../domain/entities/user_level.dart';
import '../providers/achievement_provider.dart';

// ---------------------------------------------------------------------------
// Filter enum
// ---------------------------------------------------------------------------

enum _AchievementFilter { all, unlocked, locked }

final _filterProvider =
    StateProvider.autoDispose<_AchievementFilter>((_) => _AchievementFilter.all);

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() =>
      _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  late final ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final achievements = ref.watch(achievementsProvider);
    final filter = ref.watch(_filterProvider);
    // Trigger confetti + snack when a new achievement unlocks
    ref.listen<AchievementEntity?>(
      newlyUnlockedAchievementProvider,
      (_, next) {
        if (next != null) {
          _confettiController.play();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            context.showSnack(next.unlockMessage);
            // Clear so it doesn't re-trigger
            ref.read(newlyUnlockedAchievementProvider.notifier).state = null;
          });
        }
      },
    );

    final int totalCount = achievements.length;
    final int unlockedCount = achievements.where((a) => a.isUnlocked).length;
    final userLevel = ref.watch(userLevelProvider);

    final List<AchievementEntity> filtered = switch (filter) {
      _AchievementFilter.all => achievements,
      _AchievementFilter.unlocked =>
        achievements.where((a) => a.isUnlocked).toList(),
      _AchievementFilter.locked =>
        achievements.where((a) => !a.isUnlocked).toList(),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Achievements'),
        leading: const BackButton(),
      ),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ── Level card ───────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: _LevelCard(level: userLevel),
                ),
              ),

              // ── Achievement progress header ───────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: _ProgressHeader(
                    unlocked: unlockedCount,
                    total: totalCount,
                  ),
                ),
              ),

              // ── Filter chips ─────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: _FilterChips(
                    selected: filter,
                    unlockedCount: unlockedCount,
                    lockedCount: totalCount - unlockedCount,
                    onSelected: (f) =>
                        ref.read(_filterProvider.notifier).state = f,
                  ),
                ),
              ),

              // ── Achievement grid ─────────────────────────────────────────
              filtered.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          filter == _AchievementFilter.unlocked
                              ? 'No achievements unlocked yet.\nKeep going!'
                              : 'All achievements unlocked! 🎉',
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.huge,
                      ),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final AchievementEntity a = filtered[i];
                          return _AchievementCard(
                            achievement: a,
                            onTap: () => _showDetail(context, a),
                          );
                        },
                      ),
                    ),
            ],
          ),

          // ── Confetti burst centred at top ─────────────────────────────
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 30,
              maxBlastForce: 40,
              minBlastForce: 15,
              emissionFrequency: 0.05,
              colors: [
                context.colors.primary,
                context.colors.tertiary,
                Colors.amber,
                Colors.green,
                Colors.pink,
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context, AchievementEntity achievement) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (_) => _AchievementDetailSheet(achievement: achievement),
    );
  }
}

// ---------------------------------------------------------------------------
// Level card
// ---------------------------------------------------------------------------

class _LevelCard extends StatelessWidget {
  final UserLevel level;
  const _LevelCard({required this.level});

  @override
  Widget build(BuildContext context) {
    final tier = level.frameTier;
    final hasTier = tier != FrameTier.none;
    final tierColor = hasTier ? tier.solidColor : context.colors.primary;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brXl,
        side: BorderSide(
          color: hasTier
              ? tierColor.withValues(alpha: 0.5)
              : context.colors.outline.withValues(alpha: 0.22),
          width: hasTier ? 1.5 : 1,
        ),
      ),
      color: hasTier
          ? tierColor.withValues(alpha: 0.06)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Level badge
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tierColor.withValues(alpha: 0.15),
                    border: Border.all(
                      color: tierColor.withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${level.level}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: tierColor,
                      ),
                    ),
                  ),
                ),
                AppSpacing.hMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Level ${level.level} · ${level.title}',
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (hasTier) ...[
                        AppSpacing.vXs,
                        Row(
                          children: [
                            Icon(Icons.shield_rounded,
                                size: 13, color: tierColor,),
                            const SizedBox(width: 4),
                            Text(
                              '${tier.label} Frame unlocked',
                              style: context.text.labelSmall?.copyWith(
                                color: tierColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '${level.totalXp} XP',
                  style: context.text.labelMedium?.copyWith(
                    color: tierColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            AppSpacing.vMd,
            // XP progress bar
            ClipRRect(
              borderRadius: AppRadius.brPill,
              child: LinearProgressIndicator(
                value: level.progress,
                minHeight: 7,
                backgroundColor: tierColor.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(tierColor),
              ),
            ),
            AppSpacing.vXs,
            level.isMaxLevel
                ? Text(
                    'Max level reached!',
                    style: context.text.labelSmall?.copyWith(
                      color: tierColor,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : Text(
                    '${level.xpInCurrentLevel} / ${level.xpNeededForNextLevel} XP to Level ${level.level + 1}',
                    style: context.text.labelSmall?.copyWith(
                      color: context.colors.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress header
// ---------------------------------------------------------------------------

class _ProgressHeader extends StatelessWidget {
  final int unlocked;
  final int total;

  const _ProgressHeader({required this.unlocked, required this.total});

  @override
  Widget build(BuildContext context) {
    final double progress = total > 0 ? unlocked / total : 0.0;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brXl,
        side: BorderSide(
          color: context.colors.outline.withValues(alpha: 0.22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$unlocked',
                  style: context.text.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.colors.primary,
                    height: 1,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4, left: 4),
                  child: Text(
                    '/ $total Unlocked',
                    style: context.text.titleMedium?.copyWith(
                      color: context.colors.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.vMd,
            ClipRRect(
              borderRadius: AppRadius.brPill,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor:
                    context.colors.primary.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(
                  context.colors.primary,
                ),
              ),
            ),
            AppSpacing.vSm,
            Text(
              '${(progress * 100).toStringAsFixed(0)}% complete',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Filter chips
// ---------------------------------------------------------------------------

class _FilterChips extends StatelessWidget {
  final _AchievementFilter selected;
  final int unlockedCount;
  final int lockedCount;
  final ValueChanged<_AchievementFilter> onSelected;

  const _FilterChips({
    required this.selected,
    required this.unlockedCount,
    required this.lockedCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(context, _AchievementFilter.all, 'All'),
          AppSpacing.hSm,
          _chip(
            context,
            _AchievementFilter.unlocked,
            'Unlocked ($unlockedCount)',
          ),
          AppSpacing.hSm,
          _chip(
            context,
            _AchievementFilter.locked,
            'Locked ($lockedCount)',
          ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context,
    _AchievementFilter value,
    String label,
  ) {
    final bool active = selected == value;
    return FilterChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => onSelected(value),
      showCheckmark: false,
      selectedColor: context.colors.primaryContainer,
      labelStyle: context.text.labelMedium?.copyWith(
        fontWeight: active ? FontWeight.w700 : FontWeight.w400,
        color: active
            ? context.colors.onPrimaryContainer
            : context.colors.onSurface.withValues(alpha: 0.7),
      ),
      side: BorderSide(
        color: active
            ? context.colors.primary.withValues(alpha: 0.4)
            : context.colors.outline.withValues(alpha: 0.3),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Achievement card
// ---------------------------------------------------------------------------

class _AchievementCard extends StatelessWidget {
  final AchievementEntity achievement;
  final VoidCallback onTap;

  const _AchievementCard({
    required this.achievement,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color tierColor = achievement.tierColor;
    final bool unlocked = achievement.isUnlocked;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: unlocked
              ? tierColor.withValues(alpha: 0.08)
              : context.colors.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: AppRadius.brXl,
          border: Border.all(
            color: unlocked
                ? tierColor.withValues(alpha: 0.35)
                : context.colors.outline.withValues(alpha: 0.2),
            width: unlocked ? 1.5 : 1,
          ),
        ),
        child: Stack(
          children: [
            // Main content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AppSpacing.vSm,
                  // Emoji
                  ColorFiltered(
                    colorFilter: unlocked
                        ? const ColorFilter.mode(
                            Colors.transparent,
                            BlendMode.saturation,
                          )
                        : const ColorFilter.matrix(<double>[
                            0.2126, 0.7152, 0.0722, 0, 0, //
                            0.2126, 0.7152, 0.0722, 0, 0, //
                            0.2126, 0.7152, 0.0722, 0, 0, //
                            0, 0, 0, 0.45, 0, //
                          ]),
                    child: Text(
                      achievement.emoji,
                      style: const TextStyle(fontSize: 38),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  AppSpacing.vSm,

                  // Title
                  Text(
                    achievement.title,
                    style: context.text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: unlocked
                          ? context.colors.onSurface
                          : context.colors.onSurface.withValues(alpha: 0.5),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppSpacing.vSm,

                  // Progress bar
                  ClipRRect(
                    borderRadius: AppRadius.brPill,
                    child: LinearProgressIndicator(
                      value: achievement.progress,
                      minHeight: 4,
                      backgroundColor: unlocked
                          ? tierColor.withValues(alpha: 0.15)
                          : context.colors.outline.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        unlocked
                            ? tierColor
                            : context.colors.primary
                                .withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  AppSpacing.vXs,

                  // Count label
                  Text(
                    '${achievement.currentCount} / ${achievement.requiredCount}',
                    style: context.text.labelSmall?.copyWith(
                      color: context.colors.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                  AppSpacing.vSm,

                  // Tier badge
                  _TierBadge(tier: achievement.tier, color: tierColor),
                ],
              ),
            ),

            // Locked overlay
            if (!unlocked)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: context.colors.surface.withValues(alpha: 0.25),
                    borderRadius: AppRadius.brXl,
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: context.colors.onSurface.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ),
              ),

            // Unlocked check badge
            if (unlocked)
              Positioned(
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: tierColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: Colors.white,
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
// Tier badge
// ---------------------------------------------------------------------------

class _TierBadge extends StatelessWidget {
  final AchievementTier tier;
  final Color color;

  const _TierBadge({required this.tier, required this.color});

  String get _label {
    switch (tier) {
      case AchievementTier.bronze:
        return 'Bronze';
      case AchievementTier.silver:
        return 'Silver';
      case AchievementTier.gold:
        return 'Gold';
      case AchievementTier.platinum:
        return 'Platinum';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppRadius.brPill,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        _label,
        style: context.text.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Achievement detail bottom sheet
// ---------------------------------------------------------------------------

class _AchievementDetailSheet extends StatelessWidget {
  final AchievementEntity achievement;

  const _AchievementDetailSheet({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final Color tierColor = achievement.tierColor;
    final bool unlocked = achievement.isUnlocked;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.outline.withValues(alpha: 0.35),
              borderRadius: AppRadius.brPill,
            ),
          ),
          AppSpacing.vXl,

          // Emoji
          Text(
            achievement.emoji,
            style: const TextStyle(fontSize: 56),
            textAlign: TextAlign.center,
          ),
          AppSpacing.vMd,

          // Title + tier badge
          Text(
            achievement.title,
            style: context.text.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          AppSpacing.vSm,
          _TierBadge(tier: achievement.tier, color: tierColor),
          AppSpacing.vMd,

          // Description
          Text(
            achievement.description,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurface.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
          AppSpacing.vXl,

          // Progress
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.brPill,
                  child: LinearProgressIndicator(
                    value: achievement.progress,
                    minHeight: 8,
                    backgroundColor: tierColor.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(tierColor),
                  ),
                ),
              ),
              AppSpacing.hMd,
              Text(
                '${achievement.currentCount} / ${achievement.requiredCount}',
                style: context.text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tierColor,
                ),
              ),
            ],
          ),
          AppSpacing.vMd,

          // Unlock date or locked message
          if (unlocked && achievement.unlockedAt != null)
            Text(
              'Unlocked ${_formatDate(achievement.unlockedAt!)}',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurface.withValues(alpha: 0.5),
              ),
            )
          else if (!unlocked)
            Text(
              '${achievement.requiredCount - achievement.currentCount} more to go',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurface.withValues(alpha: 0.5),
              ),
            ),

          AppSpacing.vXl,
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
