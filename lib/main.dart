import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/constants/app_constants.dart';
import 'core/services/alarm_service.dart';
import 'core/services/crash_analytics_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/user_level_service.dart';
import 'core/utils/app_logger.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/categories/presentation/providers/category_provider.dart';
import 'features/categories/data/repositories/category_repository_impl.dart';
import 'features/categories/domain/entities/category_entity.dart';
import 'features/categories/data/datasources/category_local_datasource.dart';
import 'package:uuid/uuid.dart';

import 'features/focus/data/datasources/focus_local_datasource.dart';
import 'features/focus/presentation/providers/focus_provider.dart';
import 'features/todo/data/datasources/todo_local_datasource.dart';
import 'features/todo/presentation/providers/todo_provider.dart';

// Background notification handler — must be a top-level function.
@pragma('vm:entry-point')
void _onBackgroundNotificationResponse(NotificationResponse response) {
  final payload = response.payload;
  if (payload == null) return;
  try {
    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    final taskId = decoded['taskId'] as String?;
    final title = decoded['title'] as String? ?? '';
    if (taskId == null) return;

    SharedPreferences.getInstance().then((prefs) {
      switch (response.actionId) {
        case 'snooze_5':
          // Re-schedule via stored data when app wakes
          prefs.setString('pending_alarm_snooze_id', taskId);
          prefs.setString('pending_alarm_snooze_title', title);
          prefs.setInt('pending_alarm_snooze_minutes', 5);
        case 'snooze_10':
          prefs.setString('pending_alarm_snooze_id', taskId);
          prefs.setString('pending_alarm_snooze_title', title);
          prefs.setInt('pending_alarm_snooze_minutes', 10);
        case 'dismiss':
          break;
        default:
          // Body tap — store for navigation when app opens
          prefs.setString('pending_alarm_task_id', taskId);
          prefs.setString('pending_alarm_task_title', title);
      }
    });
  } catch (_) {}
}

Future<void> main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Lock portrait orientation on phones.
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Catch any uncaught Flutter framework errors.
    FlutterError.onError = (details) {
      AppLogger.e(
        'FlutterError: ${details.exceptionAsString()}',
        details.exception,
        details.stack,
      );
      CrashAnalyticsService.instance.recordError(
        details.exception,
        details.stack,
        reason: 'FlutterError: ${details.exceptionAsString()}',
      );
      if (kDebugMode) FlutterError.presentError(details);
    };

    // ── Hive ────────────────────────────────────────────────────────────────
    await Hive.initFlutter();

    final todoBox = await openTodoBox();
    final categoryBox = await openCategoryBox();
    final focusSessionBox = await openFocusSessionBox();

    await categoryBox.clear();

    // ── Shared preferences ──────────────────────────────────────────────────
    final prefs = await SharedPreferences.getInstance();

    // Track daily logins for the gamification level system.
    await UserLevelService(prefs).recordLogin();

    // ── Services ────────────────────────────────────────────────────────────
    await NotificationService.instance.init(
      onNotificationResponse: (response) {
        // Foreground / background tap handler
        final payload = response.payload;
        if (payload == null) return;
        try {
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          final taskId = decoded['taskId'] as String?;
          final title = decoded['title'] as String? ?? '';
          if (taskId == null) return;

          switch (response.actionId) {
            case 'snooze_5':
              AlarmService.instance.snoozeAlarm(
                taskId: taskId,
                taskTitle: title,
                minutes: 5,
              );
            case 'snooze_10':
              AlarmService.instance.snoozeAlarm(
                taskId: taskId,
                taskTitle: title,
                minutes: 10,
              );
            case 'dismiss':
              AlarmService.instance.cancelAlarm(taskId);
            default:
              // Body tap → navigate to alarm screen
              alarmNavigationNotifier.value = {
                'taskId': taskId,
                'title': title,
              };
          }
        } catch (_) {}
      },
      onBackgroundNotificationResponse: _onBackgroundNotificationResponse,
    );

    // ── Handle pending alarms from killed-app / background snooze ───────────
    final pendingSnoozeId = prefs.getString('pending_alarm_snooze_id');
    if (pendingSnoozeId != null) {
      final snoozeTitle =
          prefs.getString('pending_alarm_snooze_title') ?? '';
      final snoozeMinutes = prefs.getInt('pending_alarm_snooze_minutes') ?? 5;
      await AlarmService.instance.snoozeAlarm(
        taskId: pendingSnoozeId,
        taskTitle: snoozeTitle,
        minutes: snoozeMinutes,
      );
      await prefs.remove('pending_alarm_snooze_id');
      await prefs.remove('pending_alarm_snooze_title');
      await prefs.remove('pending_alarm_snooze_minutes');
    }

    // If app was launched from an alarm notification, set pending navigation.
    final launchDetails =
        await NotificationService.instance.plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      final payload = launchDetails?.notificationResponse?.payload;
      if (payload != null) {
        try {
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          final taskId = decoded['taskId'] as String?;
          final title = decoded['title'] as String? ?? '';
          if (taskId != null) {
            alarmNavigationNotifier.value = {
              'taskId': taskId,
              'title': title,
            };
          }
        } catch (_) {}
      }
    }

    if (AppConstants.kFirebaseEnabled) {
      await CrashAnalyticsService.instance.init();
    }

    // ── Seed default categories once at startup ─────────────────────────────
    // Prevents duplicate defaults when screens rebuild.
    if (categoryBox.values.isEmpty) {
      // Create the same defaults as CategoryController.
      final defaults = [
        (name: 'Work', colorHex: '#2196F3', iconCodePoint: Icons.work_outline.codePoint),
        (name: 'Personal', colorHex: '#9C27B0', iconCodePoint: Icons.person_outline.codePoint),
        (name: 'Health', colorHex: '#4CAF50', iconCodePoint: Icons.favorite_outline.codePoint),
        (name: 'Shopping', colorHex: '#FF9800', iconCodePoint: Icons.shopping_bag_outlined.codePoint),
        (name: 'Learning', colorHex: '#00BCD4', iconCodePoint: Icons.school_outlined.codePoint),
      ];

      final now = DateTime.now();
      const uuid = Uuid();
      for (var i = 0; i < defaults.length; i++) {
        final def = defaults[i];
        final entity = CategoryEntity(
          id: uuid.v4(),
          name: def.name,
          colorHex: def.colorHex,
          iconCodePoint: def.iconCodePoint,
          sortOrder: i,
          createdAt: now,
        );
        final repo = CategoryRepositoryImpl(
          CategoryLocalDataSourceImpl(categoryBox),
        );
        await repo.createCategory(entity);
      }
    }

    // ── Run app ─────────────────────────────────────────────────────────────
    runApp(
      ProviderScope(
        overrides: [
          todoBoxProvider.overrideWithValue(todoBox),
          categoryBoxProvider.overrideWithValue(categoryBox),
          focusSessionBoxProvider.overrideWithValue(focusSessionBox),
          sharedPrefsProvider.overrideWithValue(prefs),
        ],
        child: const PremiumTodoApp(),
      ),
    );
  }, (error, stack) {
    AppLogger.e('Uncaught zoned error', error, stack);
    CrashAnalyticsService.instance.recordError(error, stack);
  });
}
