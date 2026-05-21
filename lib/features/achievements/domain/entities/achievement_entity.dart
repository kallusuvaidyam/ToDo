import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Tier enum
// ---------------------------------------------------------------------------

enum AchievementTier { bronze, silver, gold, platinum }

// ---------------------------------------------------------------------------
// AchievementEntity
// ---------------------------------------------------------------------------

class AchievementEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final AchievementTier tier;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final double progress;
  final int requiredCount;
  final int currentCount;

  const AchievementEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.tier,
    required this.requiredCount,
    this.isUnlocked = false,
    this.unlockedAt,
    this.progress = 0.0,
    this.currentCount = 0,
  });

  // ---- Computed properties --------------------------------------------------

  /// Short celebration message shown in the unlock toast / dialog.
  String get unlockMessage {
    switch (tier) {
      case AchievementTier.bronze:
        return '$emoji $title unlocked! Keep going!';
      case AchievementTier.silver:
        return '$emoji $title unlocked! You\'re on a roll!';
      case AchievementTier.gold:
        return '$emoji $title unlocked! Incredible work!';
      case AchievementTier.platinum:
        return '$emoji $title unlocked! You\'re a legend!';
    }
  }

  /// Color associated with the tier.
  Color get tierColor {
    switch (tier) {
      case AchievementTier.bronze:
        return const Color(0xFFCD7F32);
      case AchievementTier.silver:
        return const Color(0xFFC0C0C0);
      case AchievementTier.gold:
        return const Color(0xFFFFD700);
      case AchievementTier.platinum:
        return const Color(0xFFE5E4E2);
    }
  }

  // ---- copyWith -------------------------------------------------------------

  AchievementEntity copyWith({
    String? id,
    String? title,
    String? description,
    String? emoji,
    AchievementTier? tier,
    bool? isUnlocked,
    DateTime? unlockedAt,
    double? progress,
    int? requiredCount,
    int? currentCount,
    bool clearUnlockedAt = false,
  }) {
    return AchievementEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      emoji: emoji ?? this.emoji,
      tier: tier ?? this.tier,
      requiredCount: requiredCount ?? this.requiredCount,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: clearUnlockedAt ? null : (unlockedAt ?? this.unlockedAt),
      progress: progress ?? this.progress,
      currentCount: currentCount ?? this.currentCount,
    );
  }

  // ---- Equatable ------------------------------------------------------------

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        emoji,
        tier,
        isUnlocked,
        unlockedAt,
        progress,
        requiredCount,
        currentCount,
      ];
}

// ---------------------------------------------------------------------------
// Base achievement templates  (isUnlocked=false, progress=0, currentCount=0)
// ---------------------------------------------------------------------------

const List<AchievementEntity> kAllAchievements = [
  // ── Task-count achievements ──────────────────────────────────────────────
  AchievementEntity(
    id: 'first_step',
    title: 'First Step',
    description: 'Complete your first task',
    emoji: '🎯',
    tier: AchievementTier.bronze,
    requiredCount: 1,
  ),
  AchievementEntity(
    id: 'getting_started',
    title: 'Getting Started',
    description: 'Complete 5 tasks',
    emoji: '⚡',
    tier: AchievementTier.bronze,
    requiredCount: 5,
  ),
  AchievementEntity(
    id: 'task_master',
    title: 'Task Master',
    description: 'Complete 25 tasks',
    emoji: '🏆',
    tier: AchievementTier.silver,
    requiredCount: 25,
  ),
  AchievementEntity(
    id: 'century_club',
    title: 'Century Club',
    description: 'Complete 100 tasks',
    emoji: '💯',
    tier: AchievementTier.gold,
    requiredCount: 100,
  ),

  // ── Streak achievements ──────────────────────────────────────────────────
  AchievementEntity(
    id: 'streak_starter',
    title: 'Streak Starter',
    description: 'Maintain a 3-day streak',
    emoji: '🔥',
    tier: AchievementTier.bronze,
    requiredCount: 3,
  ),
  AchievementEntity(
    id: 'week_warrior',
    title: 'Week Warrior',
    description: 'Maintain a 7-day streak',
    emoji: '🔥',
    tier: AchievementTier.silver,
    requiredCount: 7,
  ),
  AchievementEntity(
    id: 'month_master',
    title: 'Month Master',
    description: 'Maintain a 30-day streak',
    emoji: '🔥',
    tier: AchievementTier.gold,
    requiredCount: 30,
  ),

  // ── Time-of-day achievements ─────────────────────────────────────────────
  AchievementEntity(
    id: 'early_bird',
    title: 'Early Bird',
    description: 'Complete a task before 9 AM',
    emoji: '🌅',
    tier: AchievementTier.bronze,
    requiredCount: 1,
  ),
  AchievementEntity(
    id: 'night_owl',
    title: 'Night Owl',
    description: 'Complete a task after 10 PM',
    emoji: '🦉',
    tier: AchievementTier.bronze,
    requiredCount: 1,
  ),

  // ── Focus-session achievements ───────────────────────────────────────────
  AchievementEntity(
    id: 'pomodoro_beginner',
    title: 'Pomodoro Beginner',
    description: 'Complete 5 focus sessions',
    emoji: '⏱️',
    tier: AchievementTier.bronze,
    requiredCount: 5,
  ),
  AchievementEntity(
    id: 'focus_master',
    title: 'Focus Master',
    description: 'Complete 25 focus sessions',
    emoji: '⏱️',
    tier: AchievementTier.silver,
    requiredCount: 25,
  ),

  // ── Planning & organisation achievements ────────────────────────────────
  AchievementEntity(
    id: 'planner',
    title: 'Planner',
    description: 'Add 3 tasks with due dates',
    emoji: '📅',
    tier: AchievementTier.bronze,
    requiredCount: 3,
  ),
  AchievementEntity(
    id: 'organized',
    title: 'Organized',
    description: 'Create 5 categories',
    emoji: '🗂️',
    tier: AchievementTier.bronze,
    requiredCount: 5,
  ),

  // ── Subtask achievements ─────────────────────────────────────────────────
  AchievementEntity(
    id: 'multitasker',
    title: 'Multitasker',
    description: 'Have 5 subtasks completed',
    emoji: '📋',
    tier: AchievementTier.bronze,
    requiredCount: 5,
  ),

  // ── Daily login achievements ─────────────────────────────────────────────
  AchievementEntity(
    id: 'daily_visitor',
    title: 'Daily Visitor',
    description: 'Open the app 7 days in a row',
    emoji: '📅',
    tier: AchievementTier.bronze,
    requiredCount: 7,
  ),
  AchievementEntity(
    id: 'habit_builder',
    title: 'Habit Builder',
    description: 'Open the app 30 days in a row',
    emoji: '🔁',
    tier: AchievementTier.silver,
    requiredCount: 30,
  ),
  AchievementEntity(
    id: 'dedicated_user',
    title: 'Dedicated User',
    description: 'Open the app 100 days in a row',
    emoji: '🏅',
    tier: AchievementTier.gold,
    requiredCount: 100,
  ),

  // ── Level achievements ───────────────────────────────────────────────────
  AchievementEntity(
    id: 'level_5',
    title: 'Bronze Tier',
    description: 'Reach Level 5',
    emoji: '🥉',
    tier: AchievementTier.bronze,
    requiredCount: 5,
  ),
  AchievementEntity(
    id: 'level_10',
    title: 'Silver Tier',
    description: 'Reach Level 10',
    emoji: '🥈',
    tier: AchievementTier.silver,
    requiredCount: 10,
  ),
  AchievementEntity(
    id: 'level_20',
    title: 'Gold Tier',
    description: 'Reach Level 20',
    emoji: '🥇',
    tier: AchievementTier.gold,
    requiredCount: 20,
  ),

  // ── Daily-completion achievements ────────────────────────────────────────
  AchievementEntity(
    id: 'perfectionist',
    title: 'Perfectionist',
    description: 'Complete all tasks in a day',
    emoji: '✅',
    tier: AchievementTier.gold,
    requiredCount: 1,
  ),

  // ── Speed achievements ───────────────────────────────────────────────────
  AchievementEntity(
    id: 'speed_demon',
    title: 'Speed Demon',
    description: 'Complete 3 tasks in under 30 minutes',
    emoji: '⚡',
    tier: AchievementTier.silver,
    requiredCount: 3,
  ),

  // ── Focus-minutes achievements ───────────────────────────────────────────
  AchievementEntity(
    id: 'deep_worker',
    title: 'Deep Worker',
    description: 'Accumulate 60 focus minutes in one day',
    emoji: '🧠',
    tier: AchievementTier.silver,
    requiredCount: 60,
  ),
];
