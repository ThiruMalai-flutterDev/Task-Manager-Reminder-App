// lib/core/constants/app_constants.dart

class AppConstants {
  AppConstants._();

  // API
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
  static const String todosEndpoint = '/todos';
  static const int connectTimeoutMs = 10000;
  static const int receiveTimeoutMs = 10000;

  // Auth
  static const String tokenKey = 'auth_token';
  static const String tokenExpiryKey = 'token_expiry';
  static const String userKey = 'user_data';
  static const int tokenExpiryHours = 24;

  // Retry
  static const int maxRetryAttempts = 2;
  static const int retryDelaySeconds = 2;

  // Task
  static const int searchDebounceMs = 300;
  static const int undoDeleteSeconds = 5;
  static const int backgroundSyncMinutes = 15;

  // Notification Channels
  static const String notificationChannelId = 'task_manager_channel';
  static const String notificationChannelName = 'Task Manager';
  static const String backgroundChannelId = 'task_manager_bg';
  static const String backgroundChannelName = 'Background Sync';
  static const int backgroundNotificationId = 888;
  static const int overdueNotificationId = 1001;

  // Notification Types
  static const String notifTypeTaskReminder = 'task_reminder';
  static const String notifTypeTaskOverdue = 'task_overdue';
  static const String notifTypeSyncComplete = 'sync_complete';
  static const String notifTypeForceLogout = 'force_logout';

  // Hive
  static const String tasksBox = 'tasks_box';

  // Routes
  static const String routeLogin = '/login';
  static const String routeHome = '/home';
  static const String routeAddTask = '/add-task';
  static const String routeEditTask = '/edit-task';

  // App
  static const String appName = 'Task Manager';
  static const String mockBearerToken = 'mock_bearer_token_12345';
}
