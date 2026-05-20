import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Application name
  ///
  /// In en, this message translates to:
  /// **'Premium Todo'**
  String get appName;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navPlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get navPlanner;

  /// No description provided for @navFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get navFocus;

  /// No description provided for @navStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get navStats;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @greetingNight.
  ///
  /// In en, this message translates to:
  /// **'Late night'**
  String get greetingNight;

  /// No description provided for @taskEditorNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskEditorNewTitle;

  /// No description provided for @taskEditorEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEditorEditTitle;

  /// No description provided for @taskEditorTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What needs to be done?'**
  String get taskEditorTitleHint;

  /// No description provided for @taskEditorNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Add more details (optional)'**
  String get taskEditorNotesHint;

  /// No description provided for @taskEditorSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get taskEditorSave;

  /// No description provided for @taskEditorCreate.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get taskEditorCreate;

  /// No description provided for @taskEditorDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get taskEditorDueDate;

  /// No description provided for @taskEditorReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get taskEditorReminder;

  /// No description provided for @taskEditorRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get taskEditorRepeat;

  /// No description provided for @taskEditorPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get taskEditorPriority;

  /// No description provided for @taskEditorSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskEditorSubtasks;

  /// No description provided for @taskEditorCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get taskEditorCategory;

  /// No description provided for @taskEditorEstTime.
  ///
  /// In en, this message translates to:
  /// **'Est. time'**
  String get taskEditorEstTime;

  /// No description provided for @taskEditorAddSubtask.
  ///
  /// In en, this message translates to:
  /// **'Add subtask'**
  String get taskEditorAddSubtask;

  /// No description provided for @taskEditorNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get taskEditorNotSet;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get filterToday;

  /// No description provided for @filterUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get filterUpcoming;

  /// No description provided for @filterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get filterCompleted;

  /// No description provided for @filterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get filterOverdue;

  /// No description provided for @statsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'My Progress'**
  String get statsScreenTitle;

  /// No description provided for @statsStreak.
  ///
  /// In en, this message translates to:
  /// **'day streak'**
  String get statsStreak;

  /// No description provided for @statsBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get statsBestStreak;

  /// No description provided for @statsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get statsThisWeek;

  /// No description provided for @statsLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get statsLast30Days;

  /// No description provided for @statsTotalCompleted.
  ///
  /// In en, this message translates to:
  /// **'Total Done'**
  String get statsTotalCompleted;

  /// No description provided for @statsTodayCompleted.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statsTodayCompleted;

  /// No description provided for @statsFocusToday.
  ///
  /// In en, this message translates to:
  /// **'Focus Today'**
  String get statsFocusToday;

  /// No description provided for @statsRecentAchievements.
  ///
  /// In en, this message translates to:
  /// **'Recent Achievements'**
  String get statsRecentAchievements;

  /// No description provided for @statsSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all →'**
  String get statsSeeAll;

  /// No description provided for @focusScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusScreenTitle;

  /// No description provided for @focusPhaseWork.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusPhaseWork;

  /// No description provided for @focusPhaseShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short Break'**
  String get focusPhaseShortBreak;

  /// No description provided for @focusPhaseLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long Break'**
  String get focusPhaseLongBreak;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start Focus'**
  String get focusStart;

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get focusResume;

  /// No description provided for @focusReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get focusReset;

  /// No description provided for @focusSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get focusSkip;

  /// No description provided for @focusMotivationWork.
  ///
  /// In en, this message translates to:
  /// **'Stay focused 🧠'**
  String get focusMotivationWork;

  /// No description provided for @focusMotivationShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Take a breath ☕'**
  String get focusMotivationShortBreak;

  /// No description provided for @focusMotivationLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Great work! Rest well 🌟'**
  String get focusMotivationLongBreak;

  /// No description provided for @achievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievementsTitle;

  /// No description provided for @achievementsUnlocked.
  ///
  /// In en, this message translates to:
  /// **'{count} / {total} Unlocked'**
  String achievementsUnlocked(int count, int total);

  /// No description provided for @emptyAllClear.
  ///
  /// In en, this message translates to:
  /// **'All clear!'**
  String get emptyAllClear;

  /// No description provided for @emptyAllMessage.
  ///
  /// In en, this message translates to:
  /// **'You have no pending tasks. Tap + to add one.'**
  String get emptyAllMessage;

  /// No description provided for @emptyToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing for today'**
  String get emptyToday;

  /// No description provided for @emptyTodayMessage.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your day — or get a head start on tomorrow.'**
  String get emptyTodayMessage;

  /// No description provided for @emptyUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming tasks'**
  String get emptyUpcoming;

  /// No description provided for @emptyUpcomingMessage.
  ///
  /// In en, this message translates to:
  /// **'Schedule a task to see it here.'**
  String get emptyUpcomingMessage;

  /// No description provided for @emptyCompleted.
  ///
  /// In en, this message translates to:
  /// **'No completed tasks yet'**
  String get emptyCompleted;

  /// No description provided for @emptyCompletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Finish a task to start building momentum.'**
  String get emptyCompletedMessage;

  /// No description provided for @emptyOverdue.
  ///
  /// In en, this message translates to:
  /// **'No overdue tasks'**
  String get emptyOverdue;

  /// No description provided for @emptyOverdueMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'re on top of everything. Nice work.'**
  String get emptyOverdueMessage;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get actionArchive;

  /// No description provided for @actionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get actionRestore;

  /// No description provided for @actionPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get actionPin;

  /// No description provided for @actionUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get actionUnpin;

  /// No description provided for @movedToTrash.
  ///
  /// In en, this message translates to:
  /// **'Moved to trash'**
  String get movedToTrash;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @taskCreated.
  ///
  /// In en, this message translates to:
  /// **'Task created'**
  String get taskCreated;

  /// No description provided for @taskUpdated.
  ///
  /// In en, this message translates to:
  /// **'Task updated'**
  String get taskUpdated;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
