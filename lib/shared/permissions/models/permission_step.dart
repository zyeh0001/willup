/// Permission Step Model
///
/// Represents a single permission requirement with metadata for display and request handling.
/// This is a generic model used across different features (alarms, modes, app onboarding).
library;

/// Enum representing different permission request mechanisms
enum PermissionType {
  /// Standard runtime permission (shows system dialog)
  /// Examples: CAMERA, RECORD_AUDIO, POST_NOTIFICATIONS
  runtime,

  /// Special permission requiring custom settings navigation
  /// Examples: SCHEDULE_EXACT_ALARM (Android 12+), SYSTEM_ALERT_WINDOW
  specialSettings,

  /// Manifest-only permission (auto-granted, no runtime request needed)
  /// Examples: WAKE_LOCK, USE_FULL_SCREEN_INTENT, VIBRATE, DISABLE_KEYGUARD
  manifestOnly,
}

/// Represents a single permission step in the permission setup flow
class PermissionStep {
  /// Unique identifier for this permission (e.g., 'notification', 'camera')
  final String key;

  /// User-facing display title (e.g., 'Notifications', 'Camera access')
  final String title;

  /// Explanation of why this permission is needed
  final String description;

  /// How to request this permission (runtime, specialSettings, or manifestOnly)
  final PermissionType type;

  const PermissionStep({
    required this.key,
    required this.title,
    required this.description,
    required this.type,
  });
}
