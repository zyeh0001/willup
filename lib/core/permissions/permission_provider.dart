/// Riverpod Providers for Unified Permission Service
///
/// Provides dependency injection for PermissionService across the app.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:willup/core/permissions/permission_service.dart';

part 'permission_provider.g.dart';

/// Provider for singleton PermissionService
///
/// This is the main provider used across the app for all permission operations.
/// Replaces feature-specific permission service providers.
@riverpod
PermissionService permissionService(Ref ref) {
  return PermissionService();
}
