/// Alarm Permissions Provider
///
/// Riverpod providers for managing alarm permission state.
/// Uses unified PermissionService from core/permissions.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/shared/permissions/models/permission_snapshot.dart';

part 'alarm_permissions_provider.g.dart';

/// Provider for current alarm permissions snapshot
///
/// This is a FutureProvider that checks the current state of all
/// basic alarm permissions (notification + exactAlarm).
@riverpod
Future<PermissionSnapshot> alarmPermissionsSnapshot(Ref ref) async {
  final service = ref.watch(permissionServiceProvider);
  return await service.checkPermissions(PermissionKeys.basicAlarmPermissions);
}

/// Provider for checking if all basic alarm permissions are granted
///
/// Returns true only if all basic alarm permissions are granted.
@riverpod
Future<bool> hasAllAlarmPermissions(Ref ref) async {
  final service = ref.watch(permissionServiceProvider);
  return await service.hasBasicAlarmPermissions();
}

/// Provider for checking if alarm permission onboarding is completed
///
/// Returns true if user has seen the permission wizard and either
/// granted all permissions or explicitly skipped.
@riverpod
Future<bool> alarmPermissionOnboardingCompleted(Ref ref) async {
  final service = ref.watch(permissionServiceProvider);
  return await service.isFeatureOnboarded('alarm');
}
