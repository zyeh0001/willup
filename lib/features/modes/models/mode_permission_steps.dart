/// Mode Permission Steps Configuration
///
/// Defines the specific permissions required for mode functionality.
/// Permissions are staged by actual need for better UX.
///
/// Uses central PermissionKeys registry for consistency across features.
library;

import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/shared/permissions/models/permission_step.dart';

/// Notification permission required for scheduled mode notifications
///
/// Requested when user creates or edits a mode with a schedule.
/// Required on Android 13+ to show mode start notifications.
const List<PermissionStep> scheduledModePermissionSteps = [
  PermissionStep(
    key: PermissionKeys.alarmNotification,
    title: 'Notifications',
    description:
        'Allow WillUp to notify you when scheduled modes are ready to start.',
    type: PermissionType.runtime,
  ),
];

/// App blocker permissions for blocking apps during active mode sessions
///
/// Requested when user enables app blocking in a mode.
/// These are Android-specific special permissions that require settings navigation.
const List<PermissionStep> appBlockerPermissionSteps = [
  PermissionStep(
    key: PermissionKeys.usageAccess,
    title: 'Usage access',
    description:
        'Allow WillUp to detect which apps are active so it can block distractions.',
    type: PermissionType.specialSettings,
  ),
  PermissionStep(
    key: PermissionKeys.notificationListener,
    title: 'Notification listener',
    description:
        'Enable notification access so WillUp can detect browser navigation and system events.',
    type: PermissionType.specialSettings,
  ),
  PermissionStep(
    key: PermissionKeys.accessibility,
    title: 'Accessibility service',
    description:
        'Turn on the accessibility service so WillUp can intercept app launches.',
    type: PermissionType.specialSettings,
  ),
];

/// All mode permissions (for checking if all permissions are granted)
///
/// This list is used for permission status checks across mode features.
const List<PermissionStep> modePermissionSteps = [
  ...scheduledModePermissionSteps,
  ...appBlockerPermissionSteps,
];
