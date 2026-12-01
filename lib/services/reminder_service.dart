import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/task_item.dart';

class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _desktopTimer;
  final Set<String> _firedKeys = {};

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
    } catch (_) {}

    if (Platform.isAndroid) {
      try {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        const initSettings = InitializationSettings(android: androidInit);
        await _plugin.initialize(initSettings);

        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
      } catch (_) {
        // Never crash app startup if notification init fails on an Android OEM ROM
      }
    }

    _initialized = true;
  }

  int _notificationId(String taskId) => taskId.hashCode & 0x7FFFFFFF;

  Future<void> scheduleForTask(TaskItem task) async {
    await cancelForTask(task.id);
    if (task.isCompleted || task.isTrashed || task.isDeleted || task.reminderAt == null) return;

    final localTime = task.reminderAt!.toLocal();
    if (localTime.isBefore(DateTime.now())) return;

    if (Platform.isAndroid) {
      final scheduledDate = tz.TZDateTime.from(localTime, tz.local);
      const androidDetails = AndroidNotificationDetails(
        'tickflow_reminders',
        '任务提醒',
        channelDescription: '轻滴清单的任务到期提醒通知',
        importance: Importance.max,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);

      try {
        await _plugin.zonedSchedule(
          _notificationId(task.id),
          task.title,
          task.notes.isNotEmpty ? task.notes : '任务到期提醒',
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {
        // Ignore if user denied notification permissions on Android
      }
    }
  }

  Future<void> cancelForTask(String taskId) async {
    if (Platform.isAndroid && _initialized) {
      await _plugin.cancel(_notificationId(taskId));
    }
  }

  Future<void> rescheduleAll(List<TaskItem> tasks) async {
    if (!Platform.isAndroid || !_initialized) return;
    await _plugin.cancelAll();
    for (final task in tasks) {
      if (!task.isCompleted && !task.isDeleted && task.reminderAt != null) {
        await scheduleForTask(task);
      }
    }
  }

  void startForegroundWatcher({
    required List<TaskItem> Function() getTasks,
    required void Function(TaskItem task) onReminderTriggered,
  }) {
    _desktopTimer?.cancel();
    _desktopTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      final now = DateTime.now();
      for (final task in getTasks()) {
        if (task.isCompleted || task.isTrashed || task.isDeleted || task.reminderAt == null) {
          continue;
        }
        final target = task.reminderAt!.toLocal();
        final diff = now.difference(target);
        final key = '${task.id}_${target.millisecondsSinceEpoch}';
        if (diff.inSeconds >= 0 &&
            diff.inMinutes <= 2 &&
            !_firedKeys.contains(key)) {
          _firedKeys.add(key);
          onReminderTriggered(task);
        }
      }
    });
  }

  void dispose() {
    _desktopTimer?.cancel();
  }
}
