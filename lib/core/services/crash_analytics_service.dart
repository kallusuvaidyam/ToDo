import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import '../constants/app_constants.dart';
import '../utils/app_logger.dart';

/// Thin wrapper around Firebase Analytics + Crashlytics.
///
/// When [AppConstants.kFirebaseEnabled] is false, or when Firebase has not
/// been fully initialized, every method silently no-ops so the rest of the
/// app is never affected by analytics failures.
class CrashAnalyticsService {
  CrashAnalyticsService._();
  static final CrashAnalyticsService instance = CrashAnalyticsService._();

  bool _initialized = false;

  // ─────────────────────────── Lifecycle ─────────────────────────────────

  /// Must be called once after `Firebase.initializeApp()`.
  /// Safe to call multiple times — only initialises on the first call.
  Future<void> init() async {
    if (_initialized) return;
    if (!AppConstants.kFirebaseEnabled) {
      AppLogger.d('CrashAnalyticsService: Firebase disabled — skipping init.');
      _initialized = true;
      return;
    }
    try {
      // Pass all Flutter errors to Crashlytics.
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      _initialized = true;
      AppLogger.i('CrashAnalyticsService initialized.');
    } catch (e, st) {
      AppLogger.e('CrashAnalyticsService.init failed', e, st);
      // Mark as initialised anyway so we don't retry on every call.
      _initialized = true;
    }
  }

  // ─────────────────────────── Core API ──────────────────────────────────

  /// Records a non-fatal error/exception.
  void recordError(Object error, StackTrace? stack, {String? reason}) {
    if (!AppConstants.kFirebaseEnabled) return;
    try {
      FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: reason,
        fatal: false,
      );
    } catch (e, st) {
      AppLogger.e('CrashAnalyticsService.recordError failed', e, st);
    }
  }

  /// Logs a custom analytics event.
  void logEvent(String name, {Map<String, Object>? params}) {
    if (!AppConstants.kFirebaseEnabled) return;
    try {
      FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
    } catch (e, st) {
      AppLogger.e('CrashAnalyticsService.logEvent failed', e, st);
    }
  }

  /// Associates subsequent events and crash reports with [userId].
  /// Pass null to clear the association (e.g. on sign-out).
  void setUserId(String? userId) {
    if (!AppConstants.kFirebaseEnabled) return;
    try {
      FirebaseAnalytics.instance.setUserId(id: userId);
      FirebaseCrashlytics.instance.setUserIdentifier(userId ?? '');
    } catch (e, st) {
      AppLogger.e('CrashAnalyticsService.setUserId failed', e, st);
    }
  }

  // ───────────────────────── Convenience Events ──────────────────────────

  /// Fired whenever a new task is created.
  void logTaskCreated({String? categoryId, bool hasReminder = false}) {
    logEvent(
      'task_created',
      params: {
        if (categoryId != null) 'category_id': categoryId,
        'has_reminder': hasReminder.toString(),
      },
    );
  }

  /// Fired whenever a task is marked as completed.
  void logTaskCompleted({bool isHabit = false}) {
    logEvent(
      'task_completed',
      params: {'is_habit': isHabit.toString()},
    );
  }

  /// Fired at the end of a focus/Pomodoro session.
  void logFocusSessionCompleted(int durationMinutes) {
    logEvent(
      'focus_session_completed',
      params: {'duration_minutes': durationMinutes},
    );
  }

  /// Fired when an achievement/badge is unlocked.
  void logAchievementUnlocked(String achievementId) {
    logEvent(
      'achievement_unlocked',
      params: {'achievement_id': achievementId},
    );
  }

  /// Fired whenever the user's daily completion streak changes.
  void logStreakUpdated(int streakDays) {
    logEvent(
      'streak_updated',
      params: {'streak_days': streakDays},
    );
  }
}
