/// Alarm Permission Steps Configuration
///
/// Defines the specific permissions required for alarm functionality.
/// Permissions are staged by actual need for better UX.
///
/// Uses central PermissionKeys registry for consistency across features.
library;

import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/shared/permissions/models/permission_step.dart';

/// Basic permissions required for core alarm functionality
///
/// These are requested on initial alarms page access:
/// - notification: To show alarm notifications when app is closed
/// - exactAlarm: To ensure alarms fire at precise scheduled times (Android 12+)
///
/// Note: Manifest-only permissions (WAKE_LOCK, USE_FULL_SCREEN_INTENT, VIBRATE,
/// DISABLE_KEYGUARD) are not included because they don't require runtime requests.
const List<PermissionStep> basicAlarmPermissionSteps = [
  PermissionStep(
    key: PermissionKeys.alarmNotification,
    title: 'Notifications',
    description: 'Allow WillUp to trigger alarms even when the app is closed.',
    type: PermissionType.runtime,
  ),
  PermissionStep(
    key: PermissionKeys.exactAlarm,
    title: 'Exact alarm scheduling',
    description: 'Ensure alarms ring at precisely the scheduled time.',
    type: PermissionType.specialSettings, // Android 12+ special permission
  ),
];

/// Camera permission for mirror selfie mission
///
/// Requested when user selects mirror selfie mission for an alarm.
const List<PermissionStep> cameraPermissionSteps = [
  PermissionStep(
    key: PermissionKeys.camera,
    title: 'Camera access',
    description: 'Required for mirror selfie mission to verify you\'re awake.',
    type: PermissionType.runtime,
  ),
];

/// Microphone permission for voice affirmation mission
///
/// Requested when user selects voice affirmation mission for an alarm.
const List<PermissionStep> microphonePermissionSteps = [
  PermissionStep(
    key: PermissionKeys.microphone,
    title: 'Microphone access',
    description:
        'Required for voice affirmation mission to confirm you\'re alert.',
    type: PermissionType.runtime,
  ),
];

/// All alarm permissions (for legacy compatibility)
///
/// This list is used for checking if ALL permissions are granted.
/// Individual permission requests use the staged lists above.
const List<PermissionStep> alarmPermissionSteps = [
  ...basicAlarmPermissionSteps,
  ...cameraPermissionSteps,
  ...microphonePermissionSteps,
];
