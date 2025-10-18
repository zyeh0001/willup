class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.label,
    required this.isSystemApp,
    this.iconBase64,
    this.lastUpdated,
  });

  factory InstalledApp.fromJson(Map<String, dynamic> json) {
    return InstalledApp(
      packageName: json['packageName'] as String,
      label: json['label'] as String? ?? json['packageName'] as String,
      isSystemApp: json['isSystemApp'] as bool? ?? false,
      iconBase64: json['iconBase64'] as String?,
      lastUpdated: json['lastUpdated'] == null
          ? null
          : DateTime.tryParse(json['lastUpdated'] as String),
    );
  }

  final String packageName;
  final String label;
  final bool isSystemApp;
  final String? iconBase64;
  final DateTime? lastUpdated;

  InstalledApp copyWith({
    String? packageName,
    String? label,
    bool? isSystemApp,
    String? iconBase64,
    DateTime? lastUpdated,
  }) {
    return InstalledApp(
      packageName: packageName ?? this.packageName,
      label: label ?? this.label,
      isSystemApp: isSystemApp ?? this.isSystemApp,
      iconBase64: iconBase64 ?? this.iconBase64,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'label': label,
        'isSystemApp': isSystemApp,
        if (iconBase64 != null) 'iconBase64': iconBase64,
        if (lastUpdated != null) 'lastUpdated': lastUpdated!.toIso8601String(),
      };
}
