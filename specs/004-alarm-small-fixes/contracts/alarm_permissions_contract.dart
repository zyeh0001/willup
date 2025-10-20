/// Alarm Permissions Service Contract
///
/// Defines the interface for managing alarm-specific permissions.
/// This service wraps the generic PermissionManager with alarm-specific logic.
///
/// Location: lib/features/alarm/services/alarm_permissions_service.dart
/// Test: test/features/alarm/services/alarm_permissions_service_test.dart
library;

import 'package:willup/shared/permissions/models/permission_snapshot.dart';

/// Abstract interface for managing alarm-specific permissions
abstract class IAlarmPermissionsService {
  /// Check if all alarm permissions are granted
  ///
  /// Returns true only if every permission required for alarms
  /// (notification, exactAlarm, camera, microphone) is granted.
  ///
  /// This is a convenience method equivalent to:
  /// ```dart
  /// final snapshot = await getPermissionSnapshot();
  /// return snapshot.allGranted;
  /// ```
  ///
  /// Example:
  /// ```dart
  /// if (await service.hasAllPermissions()) {
  ///   // Proceed to alarms page
  /// } else {
  ///   // Show permission wizard
  /// }
  /// ```
  ///
  /// Returns: true if all alarm permissions granted, false otherwise
  Future<bool> hasAllPermissions();

  /// Get current permission snapshot for alarms
  ///
  /// Returns a snapshot containing grant status for all alarm permissions:
  /// - notification
  /// - exactAlarm (Android only)
  /// - camera
  /// - microphone
  ///
  /// Example:
  /// ```dart
  /// final snapshot = await service.getPermissionSnapshot();
  /// print('Missing: ${snapshot.missingKeys}');
  /// ```
  ///
  /// Returns: PermissionSnapshot for alarm permission keys
  Future<PermissionSnapshot> getPermissionSnapshot();

  /// Request missing alarm permissions
  ///
  /// Requests only the permissions that are currently not granted.
  /// Returns updated snapshot after request flow completes.
  ///
  /// This method delegates to PermissionManager.requestPermissions()
  /// with the list of missing keys from current snapshot.
  ///
  /// Example:
  /// ```dart
  /// final before = await service.getPermissionSnapshot();
  /// if (!before.allGranted) {
  ///   final after = await service.requestMissingPermissions();
  ///   if (after.allGranted) {
  ///     // All permissions now granted
  ///   }
  /// }
  /// ```
  ///
  /// Returns: PermissionSnapshot with updated grant status
  ///
  /// Throws:
  /// - PlatformException if unable to request permissions or open settings
  Future<PermissionSnapshot> requestMissingPermissions();

  /// Check if user has completed permission onboarding
  ///
  /// Returns true if user has seen the alarm permission wizard at least once
  /// and either granted all permissions or explicitly skipped.
  ///
  /// This is used to determine whether to show the permission wizard when
  /// navigating to the alarms page for the first time.
  ///
  /// Example:
  /// ```dart
  /// if (!await service.hasCompletedOnboarding()) {
  ///   // First time - show permission wizard
  /// } else {
  ///   // User has seen wizard before - show alarms page
  /// }
  /// ```
  ///
  /// Returns: true if onboarding completed (granted or skipped), false if first time
  Future<bool> hasCompletedOnboarding();

  /// Mark permission onboarding as completed
  ///
  /// Should be called when:
  /// - User grants all alarm permissions in the wizard
  /// - User explicitly skips the permission wizard
  ///
  /// This prevents the wizard from showing again on subsequent
  /// alarms page visits (unless permissions are revoked).
  ///
  /// Example:
  /// ```dart
  /// // In permission wizard "Skip" button handler:
  /// await service.setOnboardingCompleted();
  /// Navigator.of(context).pop();
  /// ```
  ///
  /// Returns: Future that completes when state is persisted
  Future<void> setOnboardingCompleted();
}
