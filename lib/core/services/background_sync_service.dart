// lib/core/services/background_sync_service.dart
//
// IMPORTANT: Background isolate is a SEPARATE memory space.
// - Cannot access GetX controllers from the main isolate.
// - Cannot access the main isolate's Hive instance.
// - Must init its own Hive connection independently.
// - Communicates with UI only via service.invoke() / service.on().

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../constants/app_constants.dart';
import '../../features/tasks/data/models/task_model.dart';
import '../../features/tasks/data/models/task_adapters.dart';

/// Call once in main() to configure the background service.
Future<void> initBackgroundService() async {
  final service = FlutterBackgroundService();

  // Create the notification channel for Android foreground service.
  await _createNotificationChannel();

  // FIX: AndroidConfiguration and IosConfiguration are NOT const constructors.
  final androidConfig = AndroidConfiguration(
    onStart: onBackgroundStart,
    autoStart: true,
    isForegroundMode: true,
    notificationChannelId: AppConstants.backgroundChannelId,
    initialNotificationTitle: AppConstants.appName,
    initialNotificationContent: 'Background sync active',
    foregroundServiceNotificationId: AppConstants.backgroundNotificationId,
  );

  final iosConfig = IosConfiguration(
    autoStart: true,
    onForeground: onBackgroundStart,
    // iOS limitation: background_fetch minimum interval is 15 min and
    // not guaranteed. OS may defer based on battery & usage patterns.
    // See README for full iOS background limitations.
  );

  await service.configure(
    androidConfiguration: androidConfig,
    iosConfiguration: iosConfig,
  );
}

/// Entry point for the background isolate.
/// @pragma ensures Dart doesn't tree-shake this in release builds.
@pragma('vm:entry-point')
Future<void> onBackgroundStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Init dependencies independently (NOT shared with main isolate) ──────
  await Hive.initFlutter();

  // Register adapters in background isolate separately
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(TaskPriorityAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(TaskStatusAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(TaskModelAdapter());
  }

  final taskBox = await Hive.openBox<TaskModel>(AppConstants.tasksBox);

  final notifications = FlutterLocalNotificationsPlugin();
  await notifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  // Listen for stop command from main isolate (fired on logout)
  service.on('stopService').listen((_) {
    service.stopSelf();
  });

  int previousOverdueCount = 0;

  // ── Periodic sync every 15 minutes ──────────────────────────────────────
  Timer.periodic(
    Duration(minutes: AppConstants.backgroundSyncMinutes),
    (timer) async {
      final overdueCount = await _syncTasks(taskBox, notifications);

      if (overdueCount > previousOverdueCount) {
        await _notifyOverdue(notifications, overdueCount);
      }
      previousOverdueCount = overdueCount;

      // Send data to UI isolate if app is in foreground
      service.invoke('syncComplete', {
        'overdueCount': overdueCount,
        'timestamp': DateTime.now().toIso8601String(),
      });
    },
  );
}

/// Marks tasks as overdue locally. Returns overdue count.
Future<int> _syncTasks(
  Box<TaskModel> box,
  FlutterLocalNotificationsPlugin notifications,
) async {
  int count = 0;
  final now = DateTime.now();

  for (final task in box.values) {
    if (now.isAfter(task.dueDate) && task.status == TaskStatus.pending) {
      await box.put(task.id, task.copyWith(status: TaskStatus.overdue));
      count++;
    } else if (task.status == TaskStatus.overdue) {
      count++;
    }
  }

  return count;
}

Future<void> _notifyOverdue(
  FlutterLocalNotificationsPlugin n,
  int count,
) async {
  await n.show(
    AppConstants.overdueNotificationId,
    'Tasks Overdue',
    'You have $count overdue task${count != 1 ? 's' : ''}',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        AppConstants.notificationChannelId,
        AppConstants.notificationChannelName,
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
    payload: '{"type":"${AppConstants.notifTypeTaskOverdue}"}',
  );
}

Future<void> _createNotificationChannel() async {
  const channel = AndroidNotificationChannel(
    AppConstants.backgroundChannelId,
    AppConstants.backgroundChannelName,
    importance: Importance.low,
  );
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}
