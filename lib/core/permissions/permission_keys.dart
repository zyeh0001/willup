/// Central Permission Keys Registry
///
/// Single source of truth for all permission keys used across the app.
/// Using namespaced keys (feature.permission) to avoid conflicts.
library;

/// Central registry of all permission keys
///
/// Namespacing convention: 'feature.permissionName'
/// - alarm.* : Alarm feature permissions
/// - mission.* : Mission-specific permissions (shared across alarms)
/// - appBlocker.* : App blocker/modes permissions
/// - future.* : Reserved for future features
class PermissionKeys {
  // Private constructor to prevent instantiation
  PermissionKeys._();

  // ============================================================================
  // ALARM PERMISSIONS
  // ============================================================================

  /// Notification permission for triggering alarms when app is closed
  ///
  /// Platform: iOS/Android
  /// Type: Runtime permission
  static const String alarmNotification = 'alarm.notification';

  /// Exact alarm scheduling permission (Android 12+)
  ///
  /// Platform: Android only
  /// Type: Special settings permission
  static const String exactAlarm = 'alarm.exactAlarm';

  // ============================================================================
  // MISSION PERMISSIONS (Shared across alarm missions)
  // ============================================================================

  /// Camera access for mirror selfie mission
  ///
  /// Platform: iOS/Android
  /// Type: Runtime permission
  static const String camera = 'mission.camera';

  /// Microphone access for voice affirmation mission
  ///
  /// Platform: iOS/Android
  /// Type: Runtime permission
  static const String microphone = 'mission.microphone';

  // ============================================================================
  // APP BLOCKER PERMISSIONS (Modes feature)
  // ============================================================================

  /// Usage access permission to detect active apps
  ///
  /// Platform: Android only
  /// Type: Special settings permission
  static const String usageAccess = 'appBlocker.usageAccess';

  /// Notification listener to detect browser navigation and system events
  ///
  /// Platform: Android only
  /// Type: Special settings permission
  static const String notificationListener = 'appBlocker.notificationListener';

  /// Accessibility service for intercepting app launches
  ///
  /// Platform: Android only
  /// Type: Special settings permission
  static const String accessibility = 'appBlocker.accessibility';

  // ============================================================================
  // FUTURE PERMISSIONS (Reserved for upcoming features)
  // ============================================================================

  // Example for future calendar sync feature:
  // static const String calendarRead = 'calendar.read';
  // static const String calendarWrite = 'calendar.write';

  // Example for future location-based alarms:
  // static const String locationWhenInUse = 'location.whenInUse';
  // static const String locationAlways = 'location.always';

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Get all basic alarm permissions (required for core alarm functionality)
  static List<String> get basicAlarmPermissions => [
        alarmNotification,
        exactAlarm,
      ];

  /// Get all app blocker permissions
  static List<String> get appBlockerPermissions => [
        usageAccess,
        notificationListener,
        accessibility,
      ];

  /// Get camera permission (for mission)
  static List<String> get cameraPermissions => [camera];

  /// Get microphone permission (for mission)
  static List<String> get microphonePermissions => [microphone];

  /// Get all alarm-related permissions (basic + missions)
  static List<String> get allAlarmPermissions => [
        ...basicAlarmPermissions,
        ...cameraPermissions,
        ...microphonePermissions,
      ];

  /// Check if a permission key belongs to alarm feature
  static bool isAlarmPermission(String key) => key.startsWith('alarm.');

  /// Check if a permission key belongs to mission feature
  static bool isMissionPermission(String key) => key.startsWith('mission.');

  /// Check if a permission key belongs to app blocker feature
  static bool isAppBlockerPermission(String key) =>
      key.startsWith('appBlocker.');

  /// Get feature name from permission key
  static String getFeatureName(String key) {
    final parts = key.split('.');
    return parts.isNotEmpty ? parts[0] : 'unknown';
  }
}
