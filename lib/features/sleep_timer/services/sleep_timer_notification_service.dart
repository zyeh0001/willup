import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Service for managing sleep timer completion notifications
class SleepTimerNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'sleep_timer_completion';
  static const String _channelName = 'Sleep Timer';
  static const String _channelDescription = 'Notifications for sleep timer completion';

  static bool _initialized = false;
  static Future<void> Function(String route)? _navigationHandler;

  /// Initialize the notification service
  static Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;
    debugPrint('Sleep timer notification service initialized');
  }

  /// Show sleep timer completion notification
  static Future<void> showCompletionNotification() async {
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      0, // notification id
      'Sleep timer complete',
      'Your sleep timer has finished',
      notificationDetails,
      payload: 'sleep_timer_complete',
    );

    debugPrint('Sleep timer completion notification shown');
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    if (response.payload == 'sleep_timer_complete') {
      debugPrint('Sleep timer notification tapped - navigate to /sleep-timer');
      final handler = _navigationHandler;
      if (handler != null) {
        handler('/sleep-timer');
      }
    }
  }

  /// Request notification permissions (iOS)
  static Future<bool> requestPermissions() async {
    await initialize();

    final bool? granted = await _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    return granted ?? true; // Android doesn't need runtime permission for notifications
  }

  /// Registers a navigation handler to route on notification taps
  static void registerNavigationHandler(
    Future<void> Function(String route) handler,
  ) {
    _navigationHandler = handler;
  }

  /// Handles app launches triggered by the notification tap
  static Future<void> handleNotificationLaunch(
    Future<void> Function(String route) handler,
  ) async {
    await initialize();
    final details = await _notifications.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true &&
        details?.notificationResponse?.payload == 'sleep_timer_complete') {
      await handler('/sleep-timer');
    }
  }
}
