/// Permission Manager Service
///
/// Shared service for managing system permissions across different features.
/// Abstracts platform-specific permission request mechanisms.
library;

import 'package:permission_handler/permission_handler.dart'
    as permission_handler;
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/shared/permissions/models/permission_snapshot.dart';
import 'package:willup/shared/permissions/models/permission_step.dart';

/// Abstract interface for managing system permissions
abstract class IPermissionManager {
  /// Check current status of permissions by their keys
  ///
  /// Returns a [PermissionSnapshot] containing the grant status for each key.
  /// The snapshot will include all requested keys, even if they are denied.
  Future<PermissionSnapshot> checkPermissions(List<String> keys);

  /// Request permissions and navigate to settings if needed
  ///
  /// Handles different permission request mechanisms based on PermissionType:
  /// - runtime: Uses permission_handler to show system dialog
  /// - specialSettings: Opens specific settings screen (e.g., SCHEDULE_EXACT_ALARM)
  /// - manifestOnly: No action (auto-granted via manifest)
  ///
  /// Returns updated snapshot after user interaction.
  Future<PermissionSnapshot> requestPermissions(List<String> keys);

  /// Navigate to app settings page
  ///
  /// Opens the system settings page for this app where users can manually
  /// grant permissions.
  Future<void> openAppSettings();
}

/// Implementation of IPermissionManager using permission_handler package
class PermissionManager implements IPermissionManager {
  /// Map of permission keys to permission_handler Permission objects
  /// Uses namespaced keys from PermissionKeys for consistency
  final Map<String, permission_handler.Permission> _permissionMap = {
    // Alarm permissions
    PermissionKeys.alarmNotification: permission_handler.Permission.notification,
    PermissionKeys.exactAlarm: permission_handler.Permission.scheduleExactAlarm,

    // Mission permissions
    PermissionKeys.camera: permission_handler.Permission.camera,
    PermissionKeys.microphone: permission_handler.Permission.microphone,

    // App blocker permissions (Android-specific special settings)
    PermissionKeys.usageAccess: permission_handler.Permission.systemAlertWindow,
    PermissionKeys.notificationListener: permission_handler.Permission.systemAlertWindow,
    PermissionKeys.accessibility: permission_handler.Permission.systemAlertWindow,

    // Legacy keys for backward compatibility with modes feature
    'usage': permission_handler.Permission.systemAlertWindow,
    'notification': permission_handler.Permission.systemAlertWindow,
    'accessibility': permission_handler.Permission.systemAlertWindow,
  };

  /// Reference to permission steps for determining request type
  final List<PermissionStep> permissionSteps;

  PermissionManager({required this.permissionSteps});

  @override
  Future<PermissionSnapshot> checkPermissions(List<String> keys) async {
    final Map<String, bool> granted = {};

    for (final key in keys) {
      final permission = _permissionMap[key];
      if (permission == null) {
        // Unknown permission key - mark as denied
        granted[key] = false;
        continue;
      }

      final status = await permission.status;
      granted[key] = status.isGranted;
    }

    return PermissionSnapshot(granted: granted);
  }

  @override
  Future<PermissionSnapshot> requestPermissions(List<String> keys) async {
    for (final key in keys) {
      final step = _findStepByKey(key);
      if (step == null) continue;

      switch (step.type) {
        case PermissionType.runtime:
          await _requestRuntimePermission(key);
          break;
        case PermissionType.specialSettings:
          await _openSpecialSettings(key);
          break;
        case PermissionType.manifestOnly:
          // No action needed, just check status
          break;
      }
    }

    // Return updated snapshot after requests
    return checkPermissions(keys);
  }

  @override
  Future<void> openAppSettings() async {
    await permission_handler.openAppSettings();
  }

  /// Find permission step by key
  PermissionStep? _findStepByKey(String key) {
    try {
      return permissionSteps.firstWhere((step) => step.key == key);
    } catch (e) {
      return null;
    }
  }

  /// Request a runtime permission using permission_handler
  Future<void> _requestRuntimePermission(String key) async {
    print('[PermissionManager] Requesting runtime permission: $key');
    final permission = _permissionMap[key];
    if (permission == null) {
      print('[PermissionManager] ERROR: Permission not found in map for key: $key');
      return;
    }

    // Check current status first
    final status = await permission.status;
    print('[PermissionManager] Current status for $key: $status');

    // If already granted, nothing to do
    if (status.isGranted) {
      print('[PermissionManager] Permission already granted: $key');
      return;
    }

    // If permanently denied, must open app settings
    if (status.isPermanentlyDenied) {
      print('[PermissionManager] Permission permanently denied, opening settings: $key');
      await permission_handler.openAppSettings();
      return;
    }

    // If already denied once (but not permanently), go straight to settings
    // This provides better UX - user can grant permission in settings
    if (status.isDenied) {
      print('[PermissionManager] Permission denied, opening settings: $key');
      await permission_handler.openAppSettings();
      return;
    }

    // First time requesting - show system dialog
    print('[PermissionManager] First time request, showing system dialog: $key');
    final result = await permission.request();
    print('[PermissionManager] System dialog result for $key: $result');

    // If user denied, open settings so they can grant it there
    if (result.isDenied || result.isPermanentlyDenied) {
      print('[PermissionManager] User denied, opening settings: $key');
      await permission_handler.openAppSettings();
    }
  }

  /// Open special settings for platform-specific permissions
  Future<void> _openSpecialSettings(String key) async {
    print('[PermissionManager] Opening special settings for: $key');
    final permission = _permissionMap[key];
    if (permission == null) {
      print('[PermissionManager] ERROR: Permission not found in map for key: $key');
      return;
    }

    // For special permissions, request will typically open settings
    print('[PermissionManager] Requesting special permission: $key');
    final status = await permission.request();
    print('[PermissionManager] Special permission result for $key: $status');

    // If request didn't open settings automatically, open app settings
    if (!status.isGranted) {
      print('[PermissionManager] Permission not granted, opening app settings: $key');
      await permission_handler.openAppSettings();
    }
  }
}
