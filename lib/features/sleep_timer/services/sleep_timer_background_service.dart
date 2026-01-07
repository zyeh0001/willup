import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Service for scheduling background completion actions for the sleep timer
///
/// This service schedules a silent notification that triggers when the sleep
/// timer completes, ensuring the timer finishes even if the app is killed.
class SleepTimerBackgroundService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _androidChannel = MethodChannel(
    'com.willup.app/sleep_timer_background',
  );

  static const String _channelId = 'sleep_timer_background';
  static const String _channelName = 'Sleep Timer Background';
  static const String _channelDescription =
      'Silent background completion for sleep timer';
  static const int _notificationId =
      999; // Unique ID for sleep timer completion

  static bool _initialized = false;
  static bool _androidScheduled =
      false; // Best-effort flag when platform checks fail

  /// Initialize the background service
  static Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false, // Silent notification
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(initSettings);

    _initialized = true;
    debugPrint('Sleep timer background service initialized');
  }

  /// Schedule a silent completion trigger at the specified end time
  ///
  /// This schedules a notification that will be delivered at [endTime].
  /// The notification is silent and used only to trigger completion logic.
  static Future<void> scheduleCompletion(DateTime endTime) async {
    if (Platform.isAndroid) {
      try {
        await _androidChannel.invokeMethod<void>('scheduleCompletion', {
          'endTimeMillis': endTime.millisecondsSinceEpoch,
        });
        _androidScheduled = true;
        return;
      } catch (e) {
        debugPrint('Failed to schedule Android background completion: $e');
        // Fall through to local notification scheduling below as a best-effort
      }
    }

    await initialize();

    // Cancel any existing scheduled completion
    await cancel();

    final scheduledDate = tz.TZDateTime.from(endTime, tz.local);

    // Schedule a silent notification for Android
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.low, // Low importance = silent
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      ongoing: false,
      autoCancel: true,
      visibility: NotificationVisibility.secret, // Hidden from lock screen
    );

    // iOS silent notification
    const iosDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentBadge: false,
      presentSound: false,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      _notificationId,
      'Sleep Timer', // Title (won't be shown due to silent settings)
      'Timer complete', // Body (won't be shown)
      scheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'sleep_timer_background_complete',
    );

    debugPrint(
      'Scheduled silent background completion at ${endTime.toIso8601String()}',
    );
  }

  /// Cancel any scheduled completion trigger
  static Future<void> cancel() async {
    if (Platform.isAndroid) {
      try {
        await _androidChannel.invokeMethod<void>('cancelCompletion');
        _androidScheduled = false;
        return;
      } catch (e) {
        debugPrint('Failed to cancel Android background completion: $e');
        // Fall through to notification cancel as best-effort
      }
    }

    await initialize();
    await _notifications.cancel(_notificationId);
    debugPrint('Canceled scheduled background completion');
  }

  /// Check if a completion is currently scheduled
  static Future<bool> isScheduled() async {
    if (Platform.isAndroid) {
      try {
        final bool? scheduled = await _androidChannel.invokeMethod<bool>(
          'isCompletionScheduled',
        );
        if (scheduled != null) return scheduled;
      } catch (e) {
        debugPrint('Failed to query Android background completion: $e');
      }
      // Fall back to best-effort flag
      return _androidScheduled;
    }

    await initialize();
    final pendingNotifications = await _notifications
        .pendingNotificationRequests();
    return pendingNotifications.any(
      (notification) => notification.id == _notificationId,
    );
  }
}
