class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Premium Todo';
  static const String appTagline = 'Get things done, beautifully.';
  static const String appVersion = '2.0.0';

  // Hive Box Names
  static const String todosBox = 'todos_box';
  static const String categoriesBox = 'categories_box';
  static const String focusSessionsBox = 'focus_sessions_box';
  static const String attachmentsBox = 'attachments_box';
  static const String dailyStatsBox = 'daily_stats_box';
  static const String settingsBox = 'settings_box';
  static const String userBox = 'user_box';

  // Secure Storage Keys
  static const String authTokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';

  // SharedPreferences Keys
  static const String themeModeKey = 'theme_mode';
  static const String onboardingCompletedKey = 'onboarding_completed';
  static const String firstLaunchKey = 'first_launch';
  static const String guestModeKey = 'guest_mode';
  static const String lastSyncKey = 'last_sync_at';
  static const String focusGoalMinutesKey = 'focus_goal_minutes';
  static const String dailyTaskGoalKey = 'daily_task_goal';
  static const String streakFreezeUsedKey = 'streak_freeze_used';
  static const String trashAutoDeleteDaysKey = 'trash_auto_delete_days';

  // Pagination
  static const int defaultPageSize = 20;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 350);
  static const Duration longAnimation = Duration(milliseconds: 600);

  // Validation
  static const int minPasswordLength = 8;
  static const int maxTitleLength = 100;
  static const int maxNotesLength = 2000;
  static const int maxSubtaskDepth = 2;
  static const int maxAttachmentsPerTask = 10;
  static const int maxAttachmentSizeMb = 25;
  static const int maxVoiceNoteDurationSec = 120;

  // Notification channels
  static const String notificationChannelId = 'todo_reminders';
  static const String notificationChannelName = 'Task Reminders';
  static const String notificationChannelDescription =
      'Notifications for upcoming and due tasks';
  static const String focusChannelId = 'focus_sessions';
  static const String focusChannelName = 'Focus Sessions';

  // Pomodoro defaults
  static const int pomodoroWorkMinutes = 25;
  static const int pomodoroShortBreakMinutes = 5;
  static const int pomodoroLongBreakMinutes = 15;
  static const int pomodoroSessionsBeforeLongBreak = 4;

  // Streak
  static const int streakGracePeriodHours = 3;

  // Analytics / productivity
  static const int defaultDailyGoal = 5;
  static const int defaultFocusGoalMinutes = 120;

  // Firebase feature flag (set true when google-services.json is configured)
  static const bool kFirebaseEnabled = false;

  // Attachment directory name inside app documents
  static const String attachmentsDir = 'task_attachments';
  static const String voiceNotesDir = 'voice_notes';

  // Category defaults
  static const List<String> defaultCategoryColors = [
    '#6750A4',
    '#E8425A',
    '#4CAF50',
    '#FF9800',
    '#2196F3',
    '#9C27B0',
    '#00BCD4',
    '#FF5722',
  ];
}
