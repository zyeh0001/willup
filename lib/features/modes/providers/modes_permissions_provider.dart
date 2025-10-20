/// Modes Permissions Provider
///
/// Riverpod providers for managing modes/app blocker permission state.
/// Uses unified PermissionService from core/permissions.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/shared/permissions/models/permission_snapshot.dart';

part 'modes_permissions_provider.g.dart';

/// Provider for current modes permissions snapshot
///
/// This is a FutureProvider that checks the current state of all
/// app blocker permissions (usage access, notification listener, accessibility).
@riverpod
Future<PermissionSnapshot> modesPermissionsSnapshot(Ref ref) async {
  final service = ref.watch(permissionServiceProvider);
  return await service.checkPermissions(PermissionKeys.appBlockerPermissions);
}

/// Provider for checking if all modes permissions are granted
///
/// Returns true only if all app blocker permissions are granted.
@riverpod
Future<bool> hasAllModesPermissions(Ref ref) async {
  final service = ref.watch(permissionServiceProvider);
  return await service.hasAppBlockerPermissions();
}

/// Provider for checking if modes permission onboarding is completed
///
/// Returns true if user has seen the permission wizard and either
/// granted all permissions or explicitly skipped.
@riverpod
Future<bool> modesPermissionOnboardingCompleted(Ref ref) async {
  final service = ref.watch(permissionServiceProvider);
  return await service.isFeatureOnboarded('appBlocker');
}
