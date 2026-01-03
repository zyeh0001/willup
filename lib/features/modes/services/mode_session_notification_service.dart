import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Service for managing mode session completion notifications
class ModeSessionNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'mode_session_completion';
  static const String _channelName = 'Mode Session';
  static const String _channelDescription =
      'Notifications for mode session completion';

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
    debugPrint('Mode session notification service initialized');
  }

  /// Show mode session completion notification
  static Future<void> showCompletionNotification(String modeName) async {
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
      modeName.hashCode, // unique notification id based on mode name
      'Mode finished',
      '$modeName finished',
      notificationDetails,
      payload: 'mode_session_complete',
    );

    debugPrint('Mode session completion notification shown for $modeName');
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    if (response.payload == 'mode_session_complete') {
      debugPrint('Mode session notification tapped - navigate to /modes');
      final handler = _navigationHandler;
      if (handler != null) {
        handler('/modes');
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

    return granted ??
        true; // Android doesn't need runtime permission for notifications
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
        details?.notificationResponse?.payload == 'mode_session_complete') {
      await handler('/modes');
    }
  }
}
