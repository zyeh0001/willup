/// Sequential Permission Flow
///
/// Helper for requesting multiple permissions one at a time using the
/// PermissionRequestModal. Each permission is shown in a separate modal,
/// and the flow stops if user declines any permission.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/shared/permissions/widgets/permission_request_modal.dart';

void _log(String message) {
  developer.log(message, name: 'PermissionFlow');
}

/// Permission display info for all app permissions
class PermissionDisplayInfos {
  PermissionDisplayInfos._();

  // ============================================================================
  // ALARM PERMISSIONS
  // ============================================================================

  static const notification = PermissionDisplayInfo(
    key: PermissionKeys.alarmNotification,
    icon: Icons.notifications_outlined,
    title: 'Notification Access',
    description:
        'WillUp needs notification access to alert you when your alarm goes off, even when the app is closed.',
  );

  static const exactAlarm = PermissionDisplayInfo(
    key: PermissionKeys.exactAlarm,
    icon: Icons.alarm,
    title: 'Exact Alarm Scheduling',
    description:
        'WillUp needs permission to schedule alarms at precise times so you wake up exactly when planned.',
  );

  // ============================================================================
  // MISSION PERMISSIONS
  // ============================================================================

  static const camera = PermissionDisplayInfo(
    key: PermissionKeys.camera,
    icon: Icons.camera_alt_outlined,
    title: 'Camera Access',
    description:
        'WillUp needs camera access to verify your wake-up selfie and ensure you\'re really awake.',
  );

  static const microphone = PermissionDisplayInfo(
    key: PermissionKeys.microphone,
    icon: Icons.mic_outlined,
    title: 'Microphone Access',
    description:
        'WillUp needs microphone access for voice-based wake-up missions.',
  );

  // ============================================================================
  // APP BLOCKER PERMISSIONS
  // ============================================================================

  static const usageAccess = PermissionDisplayInfo(
    key: PermissionKeys.usageAccess,
    icon: Icons.app_blocking_outlined,
    title: 'Usage Access',
    description:
        'WillUp needs usage access to detect which apps are running so it can block distractions during your focus sessions.',
  );

  static const notificationListener = PermissionDisplayInfo(
    key: PermissionKeys.notificationListener,
    icon: Icons.notifications_active_outlined,
    title: 'Notification Listener',
    description:
        'WillUp needs notification access to control external media playback '
        '(like Spotify or YouTube) and detect browser navigation for website blocking.',
  );

  static const accessibility = PermissionDisplayInfo(
    key: PermissionKeys.accessibility,
    icon: Icons.accessibility_new_outlined,
    title: 'Accessibility Service',
    description:
        'WillUp needs accessibility access to intercept app launches and block distractions, including split-screen windows.',
  );

  // ============================================================================
  // LOOKUP
  // ============================================================================

  /// Get display info for a permission key
  static PermissionDisplayInfo? forKey(String key) {
    return _allInfos[key];
  }

  /// Get display infos for multiple permission keys
  static List<PermissionDisplayInfo> forKeys(List<String> keys) {
    return keys
        .map((key) => _allInfos[key])
        .whereType<PermissionDisplayInfo>()
        .toList();
  }

  static final Map<String, PermissionDisplayInfo> _allInfos = {
    PermissionKeys.alarmNotification: notification,
    PermissionKeys.exactAlarm: exactAlarm,
    PermissionKeys.camera: camera,
    PermissionKeys.microphone: microphone,
    PermissionKeys.usageAccess: usageAccess,
    PermissionKeys.notificationListener: notificationListener,
    PermissionKeys.accessibility: accessibility,
  };
}

/// Result of a sequential permission flow
class SequentialPermissionResult {
  const SequentialPermissionResult({
    required this.allGranted,
    required this.grantedKeys,
    required this.declinedKey,
  });

  /// True if all requested permissions were granted
  final bool allGranted;

  /// List of permission keys that were granted
  final List<String> grantedKeys;

  /// The permission key where user declined (null if all granted)
  final String? declinedKey;
}

/// Request permissions sequentially using the new modal design.
///
/// Shows one permission modal at a time. If user grants permission,
/// proceeds to the next one. If user declines ("Maybe Later"),
/// the flow stops and returns false.
///
/// [context] - BuildContext for showing dialogs
/// [ref] - WidgetRef for accessing permission service
/// [permissionKeys] - List of permission keys to request
///
/// Returns [SequentialPermissionResult] with details about what was granted/declined.
Future<SequentialPermissionResult> requestPermissionsSequentially({
  required BuildContext context,
  required WidgetRef ref,
  required List<String> permissionKeys,
}) async {
  final service = ref.read(permissionServiceProvider);
  final grantedKeys = <String>[];

  for (final key in permissionKeys) {
    // Check if this permission is already granted
    var snapshot = await service.checkPermissions([key]);
    if (snapshot.granted[key] == true) {
      grantedKeys.add(key);
      continue;
    }

    // Get display info for this permission
    final info = PermissionDisplayInfos.forKey(key);
    if (info == null) {
      // Skip unknown permissions
      continue;
    }

    if (!context.mounted) {
      return SequentialPermissionResult(
        allGranted: false,
        grantedKeys: grantedKeys,
        declinedKey: key,
      );
    }

    // Show the permission modal
    final modalResult = await PermissionRequestModal.show(context, info: info);

    if (modalResult == PermissionModalResult.maybeLater) {
      // User declined - stop the flow
      return SequentialPermissionResult(
        allGranted: false,
        grantedKeys: grantedKeys,
        declinedKey: key,
      );
    }

    // User tapped "Allow Access" - request the actual permission
    // This opens system settings for special permissions
    _log('Requesting permission: $key');
    await service.requestPermissions([key]);

    // Wait for app to resume from settings
    _log('Waiting for app resume...');
    await _waitForAppResume();
    _log('App resumed, checking permission...');

    // Small delay to ensure system has registered the permission change
    await Future.delayed(const Duration(milliseconds: 300));

    if (!context.mounted) {
      _log('Context no longer mounted');
      return SequentialPermissionResult(
        allGranted: false,
        grantedKeys: grantedKeys,
        declinedKey: key,
      );
    }

    // Re-check if permission was granted after user returns from settings
    snapshot = await service.checkPermissions([key]);
    _log('Permission $key granted: ${snapshot.granted[key]}');

    if (snapshot.granted[key] == true) {
      grantedKeys.add(key);
      _log('Permission granted, continuing to next...');
      // Continue to next permission automatically
    } else {
      // Permission was not granted (user denied in system settings)
      _log('Permission not granted, stopping flow');
      return SequentialPermissionResult(
        allGranted: false,
        grantedKeys: grantedKeys,
        declinedKey: key,
      );
    }
  }

  // All permissions granted
  return SequentialPermissionResult(
    allGranted: true,
    grantedKeys: grantedKeys,
    declinedKey: null,
  );
}

/// Wait for the app to go to background and then resume
/// (e.g., after user goes to system settings and comes back)
Future<void> _waitForAppResume() async {
  final completer = Completer<void>();
  bool wentToBackground = false;

  late final _AppLifecycleObserver observer;
  observer = _AppLifecycleObserver(
    onPaused: () {
      _log('App went to background');
      wentToBackground = true;
    },
    onResumed: () {
      _log('App resumed, wentToBackground: $wentToBackground');
      // Only complete if we actually went to background first
      if (wentToBackground && !completer.isCompleted) {
        WidgetsBinding.instance.removeObserver(observer);
        completer.complete();
      }
    },
  );

  WidgetsBinding.instance.addObserver(observer);

  // Timeout fallback after 30 seconds (in case lifecycle events don't fire)
  Future.delayed(const Duration(seconds: 30), () {
    if (!completer.isCompleted) {
      _log('Timeout reached, completing anyway');
      WidgetsBinding.instance.removeObserver(observer);
      completer.complete();
    }
  });

  return completer.future;
}

/// Observer to detect app lifecycle changes
class _AppLifecycleObserver extends WidgetsBindingObserver {
  _AppLifecycleObserver({required this.onPaused, required this.onResumed});

  final VoidCallback onPaused;
  final VoidCallback onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      onPaused();
    } else if (state == AppLifecycleState.resumed) {
      onResumed();
    }
  }
}

/// Check if all specified permissions are granted, and if not,
/// request them sequentially using the modal flow.
///
/// This is a convenience wrapper that first checks existing permissions
/// and only requests the missing ones.
///
/// Returns true if all permissions are granted (either already or after requesting).
Future<bool> ensurePermissions({
  required BuildContext context,
  required WidgetRef ref,
  required List<String> permissionKeys,
}) async {
  final service = ref.read(permissionServiceProvider);

  // Check which permissions are already granted
  final snapshot = await service.checkPermissions(permissionKeys);
  final missingKeys = snapshot.missingKeys;

  if (missingKeys.isEmpty) {
    // All permissions already granted
    return true;
  }

  if (!context.mounted) {
    return false;
  }

  // Request missing permissions
  final result = await requestPermissionsSequentially(
    context: context,
    ref: ref,
    permissionKeys: missingKeys,
  );

  return result.allGranted;
}
