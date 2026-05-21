import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// XP thresholds for each level (index 0 = level 1, index N = level N+1).
// ---------------------------------------------------------------------------

const List<int> _kLevelXpThresholds = [
  0,      // Level 1  – Beginner
  150,    // Level 2  – Learner
  350,    // Level 3  – Explorer
  650,    // Level 4  – Achiever
  1050,   // Level 5  – ★ Bronze Frame unlocked
  1550,   // Level 6
  2200,   // Level 7
  3000,   // Level 8
  4000,   // Level 9
  5200,   // Level 10 – ★ Silver Frame unlocked
  6600,   // Level 11
  8200,   // Level 12
  10000,  // Level 13
  12200,  // Level 14
  14700,  // Level 15
  17500,  // Level 16
  20800,  // Level 17
  24500,  // Level 18
  28700,  // Level 19
  33400,  // Level 20 – ★ Gold Frame unlocked
  39000,  // Level 21
  45000,  // Level 22
  52000,  // Level 23
  60000,  // Level 24
  69000,  // Level 25
  79500,  // Level 26
  91000,  // Level 27
  104000, // Level 28
  118500, // Level 29
  135000, // Level 30 – ★ Diamond Frame unlocked
];

const List<String> _kLevelTitles = [
  'Beginner',    // 1
  'Learner',     // 2
  'Explorer',    // 3
  'Achiever',    // 4
  'Challenger',  // 5
  'Performer',   // 6
  'Specialist',  // 7
  'Expert',      // 8
  'Veteran',     // 9
  'Master',      // 10
  'Elite',       // 11
  'Champion',    // 12
  'Hero',        // 13
  'Legend',      // 14
  'Titan',       // 15
  'Overlord',    // 16
  'Mythic',      // 17
  'Godlike',     // 18
  'Immortal',    // 19
  'Transcendent',// 20
];

// ---------------------------------------------------------------------------
// Frame tier enum
// ---------------------------------------------------------------------------

enum FrameTier { none, bronze, silver, gold, diamond }

extension FrameTierExt on FrameTier {
  String get label {
    switch (this) {
      case FrameTier.none:    return '';
      case FrameTier.bronze:  return 'Bronze';
      case FrameTier.silver:  return 'Silver';
      case FrameTier.gold:    return 'Gold';
      case FrameTier.diamond: return 'Diamond';
    }
  }

  List<Color> get gradientColors {
    switch (this) {
      case FrameTier.none:
        return [];
      case FrameTier.bronze:
        return [const Color(0xFFCD7F32), const Color(0xFFE8A87C), const Color(0xFFCD7F32)];
      case FrameTier.silver:
        return [const Color(0xFFB0B0B0), const Color(0xFFE8E8E8), const Color(0xFFB0B0B0)];
      case FrameTier.gold:
        return [const Color(0xFFFFD700), const Color(0xFFFFF176), const Color(0xFFFFD700)];
      case FrameTier.diamond:
        return [const Color(0xFF8ECAE6), const Color(0xFFE0F7FA), const Color(0xFFA8DADC), const Color(0xFF8ECAE6)];
    }
  }

  Color get solidColor {
    switch (this) {
      case FrameTier.none:    return Colors.transparent;
      case FrameTier.bronze:  return const Color(0xFFCD7F32);
      case FrameTier.silver:  return const Color(0xFFC0C0C0);
      case FrameTier.gold:    return const Color(0xFFFFD700);
      case FrameTier.diamond: return const Color(0xFF8ECAE6);
    }
  }
}

// ---------------------------------------------------------------------------
// UserLevel model
// ---------------------------------------------------------------------------

class UserLevel {
  final int level;
  final String title;
  final int totalXp;
  final int xpForCurrentLevel;
  final int xpForNextLevel;
  final FrameTier frameTier;

  const UserLevel({
    required this.level,
    required this.title,
    required this.totalXp,
    required this.xpForCurrentLevel,
    required this.xpForNextLevel,
    required this.frameTier,
  });

  /// Progress within the current level [0.0, 1.0].
  double get progress {
    final span = xpForNextLevel - xpForCurrentLevel;
    if (span <= 0) return 1.0;
    return ((totalXp - xpForCurrentLevel) / span).clamp(0.0, 1.0);
  }

  int get xpInCurrentLevel => totalXp - xpForCurrentLevel;
  int get xpNeededForNextLevel => xpForNextLevel - xpForCurrentLevel;

  bool get isMaxLevel => level >= _kLevelXpThresholds.length;

  /// Build a [UserLevel] from raw XP.
  factory UserLevel.fromXP(int xp) {
    final clampedXp = xp.clamp(0, 999999999);
    int level = 1;
    for (int i = 1; i < _kLevelXpThresholds.length; i++) {
      if (clampedXp >= _kLevelXpThresholds[i]) {
        level = i + 1;
      } else {
        break;
      }
    }
    level = level.clamp(1, _kLevelXpThresholds.length);

    final titleIndex = (level - 1).clamp(0, _kLevelTitles.length - 1);
    final title = _kLevelTitles[titleIndex];

    final xpCurrent = _kLevelXpThresholds[(level - 1).clamp(0, _kLevelXpThresholds.length - 1)];
    final xpNext = level < _kLevelXpThresholds.length
        ? _kLevelXpThresholds[level]
        : xpCurrent + 99999;

    FrameTier frame;
    if (level >= 30) {
      frame = FrameTier.diamond;
    } else if (level >= 20) {
      frame = FrameTier.gold;
    } else if (level >= 10) {
      frame = FrameTier.silver;
    } else if (level >= 5) {
      frame = FrameTier.bronze;
    } else {
      frame = FrameTier.none;
    }

    return UserLevel(
      level: level,
      title: title,
      totalXp: clampedXp,
      xpForCurrentLevel: xpCurrent,
      xpForNextLevel: xpNext,
      frameTier: frame,
    );
  }
}
