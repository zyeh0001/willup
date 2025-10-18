import 'blocked_target.dart';
import 'permission_snapshot.dart';

class AppBlockerSettings {
  AppBlockerSettings({
    required this.enabled,
    required List<BlockedTarget> blockedTargets,
    required this.permissionState,
    this.lastSavedAt,
  }) : blockedTargets = List<BlockedTarget>.unmodifiable(blockedTargets);

  factory AppBlockerSettings.disabled() {
    return AppBlockerSettings(
      enabled: false,
      blockedTargets: const <BlockedTarget>[],
      permissionState: PermissionSnapshot.initial(),
    );
  }

  final bool enabled;
  final List<BlockedTarget> blockedTargets;
  final PermissionSnapshot permissionState;
  final DateTime? lastSavedAt;

  bool get hasSelections => blockedTargets.isNotEmpty;

  AppBlockerSettings copyWith({
    bool? enabled,
    List<BlockedTarget>? blockedTargets,
    PermissionSnapshot? permissionState,
    DateTime? lastSavedAt,
  }) {
    return AppBlockerSettings(
      enabled: enabled ?? this.enabled,
      blockedTargets:
          blockedTargets ?? List<BlockedTarget>.from(this.blockedTargets),
      permissionState: permissionState ?? this.permissionState,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
    );
  }

  factory AppBlockerSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return AppBlockerSettings.disabled();
    }
    return AppBlockerSettings(
      enabled: json['enabled'] as bool? ?? false,
      blockedTargets: (json['blockedTargets'] as List<dynamic>? ?? const [])
          .map(
            (dynamic item) =>
                BlockedTarget.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      permissionState: PermissionSnapshot.fromJson(
        json['permissionState'] as Map<String, dynamic>?,
      ),
      lastSavedAt: json['lastSavedAt'] == null
          ? null
          : DateTime.tryParse(json['lastSavedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'blockedTargets': blockedTargets
        .map((BlockedTarget target) => target.toJson())
        .toList(),
    'permissionState': permissionState.toJson(),
    if (lastSavedAt != null) 'lastSavedAt': lastSavedAt!.toIso8601String(),
  };
}
