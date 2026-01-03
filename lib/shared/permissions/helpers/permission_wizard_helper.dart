import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/shared/permissions/widgets/permission_wizard.dart';

/// Simplified helper for showing permission wizards
///
/// Handles the common pattern of:
/// 1. Loading permission service
/// 2. Checking initial permissions
/// 3. Showing wizard
/// 4. Handling completion and provider invalidation
///
/// Example usage:
/// ```dart
/// final granted = await showFeaturePermissionWizard(
///   context: context,
///   ref: ref,
///   permissionKeys: PermissionKeys.basicAlarmPermissions,
///   featureName: 'alarm',
///   permissionStepsGetter: (service) => service.basicAlarmPermissionSteps,
///   onPermissionGranted: (ref) {
///     ref.invalidate(hasAllAlarmPermissionsProvider);
///     ref.invalidate(alarmPermissionOnboardingCompletedProvider);
///   },
/// );
/// ```
Future<bool?> showFeaturePermissionWizard({
  required BuildContext context,
  required WidgetRef ref,
  required List<String> permissionKeys,
  required String featureName,
  required dynamic Function(dynamic) permissionStepsGetter,
  void Function(WidgetRef)? onPermissionGranted,
  bool dismissible = true,
}) async {
  final service = ref.read(permissionServiceProvider);
  final initialSnapshot = await service.checkPermissions(permissionKeys);

  if (!context.mounted) return null;

  final granted = await showPermissionWizard(
    context: context,
    steps: permissionStepsGetter(service),
    initialSnapshot: initialSnapshot,
    requestPermissions: (keys) async {
      return await service.requestPermissions(keys);
    },
    loadPermissions: () async {
      return await service.checkPermissions(permissionKeys);
    },
    onComplete: () async {
      await service.setFeatureOnboarded(featureName);
    },
    dismissible: dismissible,
  );

  if (granted == true && onPermissionGranted != null) {
    onPermissionGranted(ref);
  }

  return granted;
}
