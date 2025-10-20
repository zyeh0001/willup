/// Permission Manager Contract
///
/// Defines the interface for the shared permission management service.
/// This contract abstracts platform-specific permission request mechanisms.
///
/// Location: lib/shared/permissions/services/permission_manager.dart
/// Test: test/shared/permissions/services/permission_manager_test.dart
library;

import 'package:willup/shared/permissions/models/permission_snapshot.dart';

/// Abstract interface for managing system permissions
abstract class IPermissionManager {
  /// Check current status of permissions by their keys
  ///
  /// Returns a [PermissionSnapshot] containing the grant status for each key.
  /// The snapshot will include all requested keys, even if they are denied.
  ///
  /// Example:
  /// ```dart
  /// final snapshot = await manager.checkPermissions(['notification', 'camera']);
  /// print(snapshot.granted); // {'notification': true, 'camera': false}
  /// ```
  ///
  /// Parameters:
  /// - [keys]: List of permission keys to check (e.g., ['notification', 'camera'])
  ///
  /// Returns: PermissionSnapshot with current grant status for all keys
  ///
  /// Throws: Never throws; returns snapshot with denied status for unavailable permissions
  Future<PermissionSnapshot> checkPermissions(List<String> keys);

  /// Request permissions and navigate to settings if needed
  ///
  /// Handles different permission request mechanisms based on PermissionType:
  /// - runtime: Uses permission_handler to show system dialog
  /// - specialSettings: Opens specific settings screen (e.g., SCHEDULE_EXACT_ALARM)
  /// - manifestOnly: No action (auto-granted via manifest)
  ///
  /// Returns updated snapshot after user interaction. Note that the snapshot
  /// may still show denied permissions if user did not grant them.
  ///
  /// Example:
  /// ```dart
  /// final snapshot = await manager.requestPermissions(['notification']);
  /// if (snapshot.granted['notification'] == true) {
  ///   // Permission granted
  /// } else {
  ///   // Permission denied or not granted yet
  /// }
  /// ```
  ///
  /// Parameters:
  /// - [keys]: List of permission keys to request
  ///
  /// Returns: PermissionSnapshot with updated grant status after request flow
  ///
  /// Throws:
  /// - PlatformException if unable to open system settings
  Future<PermissionSnapshot> requestPermissions(List<String> keys);

  /// Navigate to app settings page
  ///
  /// Opens the system settings page for this app where users can manually
  /// grant permissions. This is a fallback when permissions are permanently
  /// denied ("Don't ask again" on Android) or when special permissions
  /// require manual settings navigation.
  ///
  /// Example:
  /// ```dart
  /// await manager.openAppSettings();
  /// // User is now in system settings
  /// ```
  ///
  /// Returns: Future that completes when settings page is opened (app is paused)
  ///
  /// Throws:
  /// - PlatformException if unable to open settings
  Future<void> openAppSettings();
}
