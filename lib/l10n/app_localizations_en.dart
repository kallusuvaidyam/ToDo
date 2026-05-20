// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Premium Todo';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navPlanner => 'Planner';

  @override
  String get navFocus => 'Focus';

  @override
  String get navStats => 'Stats';

  @override
  String get navProfile => 'Profile';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get greetingNight => 'Late night';

  @override
  String get taskEditorNewTitle => 'New task';

  @override
  String get taskEditorEditTitle => 'Edit task';

  @override
  String get taskEditorTitleHint => 'What needs to be done?';

  @override
  String get taskEditorNotesHint => 'Add more details (optional)';

  @override
  String get taskEditorSave => 'Save changes';

  @override
  String get taskEditorCreate => 'Create task';

  @override
  String get taskEditorDueDate => 'Due date';

  @override
  String get taskEditorReminder => 'Reminder';

  @override
  String get taskEditorRepeat => 'Repeat';

  @override
  String get taskEditorPriority => 'Priority';

  @override
  String get taskEditorSubtasks => 'Subtasks';

  @override
  String get taskEditorCategory => 'Category';

  @override
  String get taskEditorEstTime => 'Est. time';

  @override
  String get taskEditorAddSubtask => 'Add subtask';

  @override
  String get taskEditorNotSet => 'Not set';

  @override
  String get filterAll => 'All';

  @override
  String get filterToday => 'Today';

  @override
  String get filterUpcoming => 'Upcoming';

  @override
  String get filterCompleted => 'Completed';

  @override
  String get filterOverdue => 'Overdue';

  @override
  String get statsScreenTitle => 'My Progress';

  @override
  String get statsStreak => 'day streak';

  @override
  String get statsBestStreak => 'Best';

  @override
  String get statsThisWeek => 'This Week';

  @override
  String get statsLast30Days => 'Last 30 Days';

  @override
  String get statsTotalCompleted => 'Total Done';

  @override
  String get statsTodayCompleted => 'Today';

  @override
  String get statsFocusToday => 'Focus Today';

  @override
  String get statsRecentAchievements => 'Recent Achievements';

  @override
  String get statsSeeAll => 'See all →';

  @override
  String get focusScreenTitle => 'Focus';

  @override
  String get focusPhaseWork => 'Focus';

  @override
  String get focusPhaseShortBreak => 'Short Break';

  @override
  String get focusPhaseLongBreak => 'Long Break';

  @override
  String get focusStart => 'Start Focus';

  @override
  String get focusPause => 'Pause';

  @override
  String get focusResume => 'Resume';

  @override
  String get focusReset => 'Reset';

  @override
  String get focusSkip => 'Skip';

  @override
  String get focusMotivationWork => 'Stay focused 🧠';

  @override
  String get focusMotivationShortBreak => 'Take a breath ☕';

  @override
  String get focusMotivationLongBreak => 'Great work! Rest well 🌟';

  @override
  String get achievementsTitle => 'Achievements';

  @override
  String achievementsUnlocked(int count, int total) {
    return '$count / $total Unlocked';
  }

  @override
  String get emptyAllClear => 'All clear!';

  @override
  String get emptyAllMessage => 'You have no pending tasks. Tap + to add one.';

  @override
  String get emptyToday => 'Nothing for today';

  @override
  String get emptyTodayMessage =>
      'Enjoy your day — or get a head start on tomorrow.';

  @override
  String get emptyUpcoming => 'No upcoming tasks';

  @override
  String get emptyUpcomingMessage => 'Schedule a task to see it here.';

  @override
  String get emptyCompleted => 'No completed tasks yet';

  @override
  String get emptyCompletedMessage =>
      'Finish a task to start building momentum.';

  @override
  String get emptyOverdue => 'No overdue tasks';

  @override
  String get emptyOverdueMessage => 'You\'re on top of everything. Nice work.';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionArchive => 'Archive';

  @override
  String get actionRestore => 'Restore';

  @override
  String get actionPin => 'Pin';

  @override
  String get actionUnpin => 'Unpin';

  @override
  String get movedToTrash => 'Moved to trash';

  @override
  String get archived => 'Archived';

  @override
  String get taskCreated => 'Task created';

  @override
  String get taskUpdated => 'Task updated';
}
