import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../utils/app_logger.dart';
import 'notification_service.dart';

// Global notifier: listened to by app.dart to imperatively navigate to AlarmScreen.
final ValueNotifier<Map<String, String>?> alarmNavigationNotifier =
    ValueNotifier<Map<String, String>?>(null);

class AlarmService {
  AlarmService._();
  static final AlarmService instance = AlarmService._();

  static const String alarmChannelId = 'todo_task_alarms';
  static const String alarmChannelName = 'Task Alarms';
  static const String alarmChannelDesc =
      'Full-screen alarm notifications for task due times';

  /// Returns the notification ID for [taskId].
  int idFor(String taskId) => (taskId.hashCode & 0x3fffffff) | 0x40000000;

  /// Schedule an exact alarm at [alarmTime] for a task.
  Future<void> scheduleAlarm({
    required String taskId,
    required String taskTitle,
    required DateTime alarmTime,
  }) async {
    if (alarmTime.isBefore(DateTime.now())) {
      AppLogger.w('Alarm in the past, skipping: $taskTitle');
      return;
    }

    final notifId = idFor(taskId);
    final payload = jsonEncode({'taskId': taskId, 'title': taskTitle});

    try {
      await NotificationService.instance.plugin.zonedSchedule(
        notifId,
        '⏰  $taskTitle',
        'Time to work on this task!',
        tz.TZDateTime.from(alarmTime, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            alarmChannelId,
            alarmChannelName,
            channelDescription: alarmChannelDesc,
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            category: AndroidNotificationCategory.alarm,
            enableVibration: true,
            vibrationPattern: Int64List.fromList(
              [0, 500, 300, 500, 300, 500],
            ),
            playSound: true,
            ongoing: false,
            autoCancel: false,
            actions: [
              const AndroidNotificationAction(
                'snooze_5',
                'Snooze 5 min',
                cancelNotification: true,
                showsUserInterface: false,
              ),
              const AndroidNotificationAction(
                'snooze_10',
                'Snooze 10 min',
                cancelNotification: true,
                showsUserInterface: false,
              ),
              const AndroidNotificationAction(
                'dismiss',
                'Dismiss',
                cancelNotification: true,
                showsUserInterface: false,
              ),
            ],
          ),
          iOS: const DarwinNotificationDetails(
            interruptionLevel: InterruptionLevel.timeSensitive,
            categoryIdentifier: 'alarm',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
      AppLogger.d('Alarm scheduled: "$taskTitle" at $alarmTime');
    } catch (e, st) {
      AppLogger.e('Failed to schedule alarm', e, st);
    }
  }

  /// Cancel the scheduled alarm for [taskId].
  Future<void> cancelAlarm(String taskId) async {
    try {
      await NotificationService.instance.plugin.cancel(idFor(taskId));
      AppLogger.d('Alarm cancelled for task: $taskId');
    } catch (e, st) {
      AppLogger.e('Failed to cancel alarm', e, st);
    }
  }

  /// Reschedule the alarm to fire [minutes] from now.
  Future<void> snoozeAlarm({
    required String taskId,
    required String taskTitle,
    required int minutes,
  }) async {
    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));
    await cancelAlarm(taskId);
    await scheduleAlarm(
      taskId: taskId,
      taskTitle: taskTitle,
      alarmTime: snoozeTime,
    );
    AppLogger.d('Alarm snoozed ${minutes}m: $taskTitle');
  }

  /// Called from notification response handler (foreground/background).
  void handleNotificationResponse({
    required String? payload,
    required String? actionId,
    required AlarmPreferencesCallback storePending,
  }) {
    if (payload == null) return;

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(payload) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final taskId = decoded['taskId'] as String?;
    final title = decoded['title'] as String? ?? '';
    if (taskId == null) return;

    switch (actionId) {
      case 'snooze_5':
        snoozeAlarm(taskId: taskId, taskTitle: title, minutes: 5);
      case 'snooze_10':
        snoozeAlarm(taskId: taskId, taskTitle: title, minutes: 10);
      case 'dismiss':
        cancelAlarm(taskId);
      case null:
        // Body tap → open alarm screen
        storePending(taskId, title);
        alarmNavigationNotifier.value = {'taskId': taskId, 'title': title};
    }
  }
}

typedef AlarmPreferencesCallback = Future<void> Function(
  String taskId,
  String title,
);
