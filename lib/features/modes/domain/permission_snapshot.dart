class PermissionSnapshot {
  const PermissionSnapshot({
    required this.usageAccessGranted,
    required this.notificationListenerGranted,
    required this.accessibilityGranted,
    this.lastPromptTimestamp,
    this.notes,
  });

  factory PermissionSnapshot.initial() {
    return const PermissionSnapshot(
      usageAccessGranted: false,
      notificationListenerGranted: false,
      accessibilityGranted: false,
    );
  }

  final bool usageAccessGranted;
  final bool notificationListenerGranted;
  final bool accessibilityGranted;
  final DateTime? lastPromptTimestamp;
  final String? notes;

  bool get allGranted =>
      usageAccessGranted && notificationListenerGranted && accessibilityGranted;

  PermissionSnapshot copyWith({
    bool? usageAccessGranted,
    bool? notificationListenerGranted,
    bool? accessibilityGranted,
    DateTime? lastPromptTimestamp,
    String? notes,
  }) {
    return PermissionSnapshot(
      usageAccessGranted: usageAccessGranted ?? this.usageAccessGranted,
      notificationListenerGranted:
          notificationListenerGranted ?? this.notificationListenerGranted,
      accessibilityGranted: accessibilityGranted ?? this.accessibilityGranted,
      lastPromptTimestamp: lastPromptTimestamp ?? this.lastPromptTimestamp,
      notes: notes ?? this.notes,
    );
  }

  factory PermissionSnapshot.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return PermissionSnapshot.initial();
    }
    return PermissionSnapshot(
      usageAccessGranted: json['usageAccessGranted'] as bool? ?? false,
      notificationListenerGranted:
          json['notificationListenerGranted'] as bool? ?? false,
      accessibilityGranted: json['accessibilityGranted'] as bool? ?? false,
      lastPromptTimestamp: json['lastPromptTimestamp'] == null
          ? null
          : DateTime.tryParse(json['lastPromptTimestamp'] as String),
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'usageAccessGranted': usageAccessGranted,
    'notificationListenerGranted': notificationListenerGranted,
    'accessibilityGranted': accessibilityGranted,
    if (lastPromptTimestamp != null)
      'lastPromptTimestamp': lastPromptTimestamp!.toIso8601String(),
    if (notes != null) 'notes': notes,
  };
}
