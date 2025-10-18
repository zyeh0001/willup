enum BlockedTargetType { app, website }

BlockedTargetType blockedTargetTypeFromString(String? value) {
  switch (value) {
    case 'app':
      return BlockedTargetType.app;
    case 'website':
      return BlockedTargetType.website;
    default:
      return BlockedTargetType.app;
  }
}

String blockedTargetTypeToString(BlockedTargetType type) {
  switch (type) {
    case BlockedTargetType.app:
      return 'app';
    case BlockedTargetType.website:
      return 'website';
  }
}

class BlockedTarget {
  const BlockedTarget({
    required this.id,
    required this.type,
    required this.label,
    this.icon,
    this.createdAt,
    this.addedByUser = true,
  });

  final String id;
  final BlockedTargetType type;
  final String label;
  final String? icon;
  final DateTime? createdAt;
  final bool addedByUser;

  BlockedTarget copyWith({
    String? id,
    BlockedTargetType? type,
    String? label,
    String? icon,
    DateTime? createdAt,
    bool? addedByUser,
  }) {
    return BlockedTarget(
      id: id ?? this.id,
      type: type ?? this.type,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      addedByUser: addedByUser ?? this.addedByUser,
    );
  }

  factory BlockedTarget.fromJson(Map<String, dynamic> json) {
    return BlockedTarget(
      id: json['id'] as String,
      type: blockedTargetTypeFromString(json['type'] as String?),
      label: json['label'] as String,
      icon: json['icon'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'] as String),
      addedByUser: json['addedByUser'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': blockedTargetTypeToString(type),
    'label': label,
    if (icon != null) 'icon': icon,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    'addedByUser': addedByUser,
  };
}
