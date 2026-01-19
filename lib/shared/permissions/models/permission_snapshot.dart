/// Permission Snapshot Model
///
/// Immutable snapshot of current permission grant states for a set of permission keys.
/// Used to track which permissions are granted/denied across different features.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'permission_snapshot.freezed.dart';
part 'permission_snapshot.g.dart';

@freezed
abstract class PermissionSnapshot with _$PermissionSnapshot {
  const PermissionSnapshot._();

  const factory PermissionSnapshot({
    /// Map of permission key to granted status
    /// Example: {'notification': true, 'camera': false}
    required Map<String, bool> granted,
  }) = _PermissionSnapshot;

  factory PermissionSnapshot.fromJson(Map<String, dynamic> json) =>
      _$PermissionSnapshotFromJson(json);

  /// Check if all permissions are granted
  bool get allGranted => !granted.values.contains(false);

  /// Get list of permission keys that are not yet granted
  List<String> get missingKeys => granted.entries
      .where((entry) => !entry.value)
      .map((entry) => entry.key)
      .toList();
}

/// Result of a permission request operation
class PermissionRequestResult {
  const PermissionRequestResult({
    required this.snapshot,
    required this.missing,
  });

  /// Updated permission snapshot after request
  final PermissionSnapshot snapshot;

  /// List of permission keys that are still missing/denied
  final List<String> missing;
}
