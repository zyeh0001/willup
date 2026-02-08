/// Unified Permission Service
///
/// Single service for managing all app permissions across features.
/// Replaces feature-specific permission services with a centralized approach.
library;

import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/services/app_blocker_channel.dart' as app_blocker;
import 'package:willup/shared/permissions/models/permission_snapshot.dart';
import 'package:willup/shared/permissions/models/permission_step.dart';
import 'package:willup/shared/permissions/services/permission_manager.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart' as modes;

/// Unified permission service for all features
///
/// Provides a consistent API for:
/// - Checking permission status
/// - Requesting permissions
/// - Tracking onboarding completion per feature
/// - Managing permission state
class PermissionService {
  PermissionService({PermissionManager? permissionManager})
    : _permissionManager = permissionManager ?? _createDefaultManager();

  final PermissionManager _permissionManager;

  /// Shared preferences key prefix for onboarding flags
  static const String _onboardingPrefix = 'permission_onboarding_';

  /// Create default permission manager with all app permission steps
  static PermissionManager _createDefaultManager() {
    return PermissionManager(permissionSteps: _allPermissionSteps);
  }

  /// All permission steps used across the app
  static final List<PermissionStep> _allPermissionSteps = [
    // Alarm permissions
    PermissionStep(
      key: PermissionKeys.alarmNotification,
      title: 'Notifications',
      description:
          'Allow WillUp to trigger alarms even when the app is closed.',
      type: PermissionType.runtime,
    ),
    PermissionStep(
      key: PermissionKeys.exactAlarm,
      title: 'Exact alarm scheduling',
      description: 'Ensure alarms ring at precisely the scheduled time.',
      type: PermissionType.specialSettings,
    ),
    // Mission permissions
    PermissionStep(
      key: PermissionKeys.camera,
      title: 'Camera access',
      description:
          'Required for mirror selfie mission to verify you\'re awake.',
      type: PermissionType.runtime,
    ),
    // App blocker permissions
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
          'Turn on the accessibility service so WillUp can intercept launches, including split-screen and pop-up windows.',
      type: PermissionType.specialSettings,
    ),
  ];

  static void _permissionLog(String message) {
    developer.log(message, name: 'PermissionService');
  }

  // ============================================================================
  // PERMISSION CHECKING
  // ============================================================================

  /// Check status of specific permissions
  ///
  /// Returns a snapshot showing which permissions are granted/denied.
  Future<PermissionSnapshot> checkPermissions(List<String> keys) async {
    // Check if all keys are app blocker permissions
    final bool allAppBlocker = keys.every(
      (key) => PermissionKeys.appBlockerPermissions.contains(key),
    );

    if (allAppBlocker && keys.isNotEmpty) {
      // Use native Android channel for app blocker permissions
      return await _checkAppBlockerPermissions(keys);
    }

    // Use standard permission manager for other permissions
    return await _permissionManager.checkPermissions(keys);
  }

  /// Check app blocker permissions via native Android channel
  Future<PermissionSnapshot> _checkAppBlockerPermissions(
    List<String> keys,
  ) async {
    _permissionLog('Checking app blocker permissions: $keys');
    final channel = app_blocker.AppBlockerChannel();
    try {
      final modes.PermissionSnapshot modesSnapshot = await channel
          .checkPermissions();
      _permissionLog(
        'Native check result: usage=${modesSnapshot.usageAccessGranted}, notification=${modesSnapshot.notificationListenerGranted}, accessibility=${modesSnapshot.accessibilityGranted}',
      );

      // Build a map with ONLY the requested keys (not all app blocker permissions)
      final Map<String, bool> grantedMap = {};
      for (final key in keys) {
        switch (key) {
          case PermissionKeys.usageAccess:
            grantedMap[key] = modesSnapshot.usageAccessGranted;
          case PermissionKeys.notificationListener:
            grantedMap[key] = modesSnapshot.notificationListenerGranted;
          case PermissionKeys.accessibility:
            grantedMap[key] = modesSnapshot.accessibilityGranted;
        }
      }

      return PermissionSnapshot(granted: grantedMap);
    } catch (e) {
      _permissionLog('Error checking app blocker permissions: $e');
      // Return all denied on error
      return PermissionSnapshot(granted: {for (final key in keys) key: false});
    }
  }

  /// Check if all specified permissions are granted
  Future<bool> hasAllPermissions(List<String> keys) async {
    final snapshot = await checkPermissions(keys);
    return snapshot.allGranted;
  }

  /// Check if any permissions are missing
  Future<bool> hasAnyMissingPermissions(List<String> keys) async {
    final snapshot = await checkPermissions(keys);
    return snapshot.missingKeys.isNotEmpty;
  }

  /// Get list of missing permission keys
  Future<List<String>> getMissingPermissions(List<String> keys) async {
    final snapshot = await checkPermissions(keys);
    return snapshot.missingKeys;
  }

  // ============================================================================
  // PERMISSION REQUESTING
  // ============================================================================

  /// Request specific permissions
  ///
  /// Opens system dialogs or settings as appropriate for each permission type.
  /// Returns updated snapshot and list of still-missing keys.
  Future<PermissionRequestResult> requestPermissions(List<String> keys) async {
    // Check if all keys are app blocker permissions
    final bool allAppBlocker = keys.every(
      (key) => PermissionKeys.appBlockerPermissions.contains(key),
    );

    if (allAppBlocker && keys.isNotEmpty) {
      // Use native Android channel for app blocker permissions
      return await _requestAppBlockerPermissions(keys);
    }

    // Use standard permission manager for other permissions
    final snapshot = await _permissionManager.requestPermissions(keys);

    // Determine which keys are still missing
    final missing = keys.where((key) {
      final granted = snapshot.granted[key];
      return granted == null || !granted;
    }).toList();

    return PermissionRequestResult(snapshot: snapshot, missing: missing);
  }

  /// Request app blocker permissions via native Android channel
  Future<PermissionRequestResult> _requestAppBlockerPermissions(
    List<String> keys,
  ) async {
    _permissionLog('Requesting app blocker permissions: $keys');
    final channel = app_blocker.AppBlockerChannel();
    try {
      // Map namespaced keys to legacy keys for native channel
      final legacyKeys = keys.map((key) {
        switch (key) {
          case PermissionKeys.usageAccess:
            return 'usage';
          case PermissionKeys.notificationListener:
            return 'notification';
          case PermissionKeys.accessibility:
            return 'accessibility';
          default:
            return key;
        }
      }).toList();

      _permissionLog('Mapped to legacy keys: $legacyKeys');
      final app_blocker.PermissionRequestResult result = await channel
          .requestPermissions(legacyKeys);
      _permissionLog('Native result - missing: ${result.missing}');
      _permissionLog(
        'Native result - granted: usage=${result.snapshot.usageAccessGranted}, notification=${result.snapshot.notificationListenerGranted}, accessibility=${result.snapshot.accessibilityGranted}',
      );

      // Build a map with ONLY the requested keys (not all app blocker permissions)
      final Map<String, bool> grantedMap = {};
      for (final key in keys) {
        switch (key) {
          case PermissionKeys.usageAccess:
            grantedMap[key] = result.snapshot.usageAccessGranted;
          case PermissionKeys.notificationListener:
            grantedMap[key] = result.snapshot.notificationListenerGranted;
          case PermissionKeys.accessibility:
            grantedMap[key] = result.snapshot.accessibilityGranted;
        }
      }

      final sharedSnapshot = PermissionSnapshot(granted: grantedMap);

      // Filter missing to only include keys we requested
      final filteredMissing = result.missing
          .map((legacyKey) {
            switch (legacyKey) {
              case 'usage':
                return PermissionKeys.usageAccess;
              case 'notification':
                return PermissionKeys.notificationListener;
              case 'accessibility':
                return PermissionKeys.accessibility;
              default:
                return legacyKey;
            }
          })
          .where((key) => keys.contains(key))
          .toList();

      return PermissionRequestResult(
        snapshot: sharedSnapshot,
        missing: filteredMissing,
      );
    } catch (e) {
      _permissionLog('Error requesting app blocker permissions: $e');
      // Return all denied on error
      return PermissionRequestResult(
        snapshot: PermissionSnapshot(
          granted: {for (final key in keys) key: false},
        ),
        missing: keys,
      );
    }
  }

  /// Request only the missing permissions from a list
  Future<PermissionRequestResult> requestMissingPermissions(
    List<String> keys,
  ) async {
    final currentSnapshot = await checkPermissions(keys);
    final missingKeys = currentSnapshot.missingKeys;

    if (missingKeys.isEmpty) {
      return PermissionRequestResult(snapshot: currentSnapshot, missing: []);
    }

    return await requestPermissions(missingKeys);
  }

  /// Open app settings page
  Future<void> openAppSettings() async {
    await _permissionManager.openAppSettings();
  }

  // ============================================================================
  // FEATURE ONBOARDING TRACKING
  // ============================================================================

  /// Check if user has completed permission onboarding for a feature
  ///
  /// Features: 'alarm', 'appBlocker', etc.
  Future<bool> isFeatureOnboarded(String featureKey) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_onboardingPrefix$featureKey') ?? false;
  }

  /// Mark feature permission onboarding as completed
  Future<void> setFeatureOnboarded(
    String featureKey, {
    bool completed = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_onboardingPrefix$featureKey', completed);
  }

  /// Clear feature onboarding flag (for testing or reset)
  Future<void> clearFeatureOnboarding(String featureKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_onboardingPrefix$featureKey');
  }

  /// Clear all feature onboarding flags
  Future<void> clearAllOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_onboardingPrefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }

  // ============================================================================
  // CONVENIENCE METHODS FOR SPECIFIC FEATURES
  // ============================================================================

  /// Check if basic alarm permissions are granted
  Future<bool> hasBasicAlarmPermissions() async {
    return await hasAllPermissions(PermissionKeys.basicAlarmPermissions);
  }

  /// Check if all app blocker permissions are granted
  Future<bool> hasAppBlockerPermissions() async {
    return await hasAllPermissions(PermissionKeys.appBlockerPermissions);
  }

  /// Check if camera permission is granted
  Future<bool> hasCameraPermission() async {
    return await hasAllPermissions(PermissionKeys.cameraPermissions);
  }

  /// Check if microphone permission is granted
  Future<bool> hasMicrophonePermission() async {
    return await hasAllPermissions(PermissionKeys.microphonePermissions);
  }

  /// Get permission steps for specific permission keys
  List<PermissionStep> getPermissionSteps(List<String> keys) {
    return _allPermissionSteps
        .where((step) => keys.contains(step.key))
        .toList();
  }

  /// Get basic alarm permission steps
  List<PermissionStep> get basicAlarmPermissionSteps {
    return getPermissionSteps(PermissionKeys.basicAlarmPermissions);
  }

  /// Get app blocker permission steps
  List<PermissionStep> get appBlockerPermissionSteps {
    return getPermissionSteps(PermissionKeys.appBlockerPermissions);
  }

  /// Get camera permission steps
  List<PermissionStep> get cameraPermissionSteps {
    return getPermissionSteps(PermissionKeys.cameraPermissions);
  }

  /// Get microphone permission steps
  List<PermissionStep> get microphonePermissionSteps {
    return getPermissionSteps(PermissionKeys.microphonePermissions);
  }
}
