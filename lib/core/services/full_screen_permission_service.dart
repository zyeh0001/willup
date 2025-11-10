import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'full_screen_permission_service.g.dart';

/// Service for managing Android full-screen alarm permission
///
/// This is a temporary service that will be migrated to the onboarding flow
/// in the future. It is designed to be modular and easy to remove/relocate.
///
/// TODO: Remove when onboarding flow is implemented
class FullScreenPermissionService {
  static const _platform = MethodChannel('com.example.willup/alarm');

  /// Check if the app has full-screen alarm permission (Android-specific)
  Future<bool> checkFullScreenPermission() async {
    try {
      final hasPermission = await _platform.invokeMethod<bool>(
        'checkFullScreenPermission',
      );
      return hasPermission ?? true; // Default to true to avoid false negatives
    } catch (e) {
      // Ignore errors - assume permission granted to avoid blocking users
      return true;
    }
  }

  /// Request full-screen alarm permission by opening system settings
  Future<void> requestFullScreenPermission() async {
    try {
      await _platform.invokeMethod('requestFullScreenPermission');
    } catch (e) {
      // Ignore errors - user can manually enable in settings
    }
  }
}

// Riverpod Providers

/// Provider for accessing the FullScreenPermissionService
///
/// Usage: `ref.read(fullScreenPermissionServiceProvider)`
///
/// TODO: Remove when onboarding flow is implemented
@riverpod
FullScreenPermissionService fullScreenPermissionService(Ref ref) {
  return FullScreenPermissionService();
}

/// Notifier for tracking full-screen permission status
///
/// TODO: Remove when onboarding flow is implemented
@riverpod
class HasFullScreenPermission extends _$HasFullScreenPermission {
  @override
  bool build() {
    return true; // Default optimistic - assume permission granted
  }

  void update(bool value) {
    state = value;
  }
}
