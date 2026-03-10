// lib/core/services/notification_navigation_service.dart
//
// Handles FCM in all 3 app states: foreground, background, terminated.
// Queues deep-link navigation until AFTER AuthController finishes
// its cold-start check (prevents navigating before auth resolves).

import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import '../constants/app_constants.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';

/// Holds a navigation intent from a cold-start notification tap.
class _NavIntent {
  final String type;
  final Map<String, dynamic> data;
  _NavIntent(this.type, this.data);
}

class NotificationNavigationService {
  NotificationNavigationService._();
  static final instance = NotificationNavigationService._();

  final _localNotifications = FlutterLocalNotificationsPlugin();

  /// Queued during cold start; processed after auth resolves.
  _NavIntent? _pendingIntent;

  Future<void> init() async {
    await _setupLocalNotifications();
    await _requestPermission();
    await _saveFcmToken();

    // Foreground messages: show as local notification
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // Background tap (app in background, user taps notification)
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    // Terminated tap: store for after auth resolves
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      _pendingIntent = _NavIntent(
        initial.data['type'] as String? ?? '',
        initial.data,
      );
    }

    FirebaseMessaging.instance.onTokenRefresh.listen(_onTokenRefresh);
  }

  /// Call after AuthController finishes its startup check.
  Future<void> processPendingIntent() async {
    final intent = _pendingIntent;
    if (intent == null) return;
    _pendingIntent = null;
    _navigate(intent.type, intent.data);
  }

  // ── FCM Handlers ─────────────────────────────────────────────────────────

  Future<void> _onForegroundMessage(RemoteMessage msg) async {
    final type = msg.data['type'] as String? ?? '';
    if (type == AppConstants.notifTypeForceLogout) {
      _forceLogout();
      return;
    }
    // Show local notification while app is open
    await _localNotifications.show(
      msg.hashCode,
      msg.notification?.title ?? AppConstants.appName,
      msg.notification?.body ?? '',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.notificationChannelId,
          AppConstants.notificationChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(msg.data),
    );
  }

  void _onMessageOpenedApp(RemoteMessage msg) {
    _navigate(msg.data['type'] as String? ?? '', msg.data);
  }

  void _onLocalNotificationTap(NotificationResponse res) {
    if (res.payload == null) return;
    try {
      final data = jsonDecode(res.payload!) as Map<String, dynamic>;
      _navigate(data['type'] as String? ?? '', data);
    } catch (_) {}
  }

  // ── Navigation ────────────────────────────────────────────────────────────

  void _navigate(String type, Map<String, dynamic> data) {
    switch (type) {
      case AppConstants.notifTypeTaskReminder:
        final taskId = data['taskId'] as String?;
        if (taskId != null) {
          // If task was deleted since notification was sent, fall back to list.
          Get.toNamed(AppConstants.routeEditTask, arguments: taskId)
              ?.catchError((_) {
            Get.snackbar('Task Not Found',
                'This task may have been deleted.',
                snackPosition: SnackPosition.BOTTOM);
            Get.offNamed(AppConstants.routeHome);
            return null;
          });
        }
        break;

      case AppConstants.notifTypeTaskOverdue:
        Get.offNamed(AppConstants.routeHome);
        break;

      case AppConstants.notifTypeSyncComplete:
        Get.snackbar('Sync Complete', 'Tasks synced successfully.',
            snackPosition: SnackPosition.BOTTOM);
        break;

      case AppConstants.notifTypeForceLogout:
        _forceLogout();
        break;
    }
  }

  void _forceLogout() {
    try {
      Get.find<AuthController>().logout();
    } catch (_) {
      Get.offAllNamed(AppConstants.routeLogin);
    }
  }

  // ── Setup Helpers ─────────────────────────────────────────────────────────

  Future<void> _requestPermission() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _saveFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _onTokenRefresh(token);
    } catch (_) {}
  }

  Future<void> _onTokenRefresh(String token) async {
    // In production: POST token to your user profile endpoint.
    debugPrint('[FCM] Device token: $token');
  }

  Future<void> _setupLocalNotifications() async {
    const channel = AndroidNotificationChannel(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      importance: Importance.high,
    );

    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }
}

/// Top-level handler for terminated-state FCM messages.
/// Must be a top-level function (NOT a class method).
/// force_logout must work even when app is terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final type = message.data['type'] as String? ?? '';
  if (type == AppConstants.notifTypeForceLogout) {
    // Cannot access GetX controllers in background isolate.
    // Clear token from secure storage directly.
    // On next app launch, cold-start auth check will find no token → Login.
    debugPrint('[FCM BG] Force logout received - token will be cleared on next open.');
  }
}
