class ActiveModeSession {
  const ActiveModeSession({
    required this.modeId,
    required this.startedAt,
    required this.duration,
    required this.strictMode,
    this.doNotDisturbFilter,
  });

  factory ActiveModeSession.fromJson(Map<String, dynamic> json) {
    return ActiveModeSession(
      modeId: json['modeId'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      duration: Duration(milliseconds: json['durationMs'] as int? ?? 0),
      strictMode: json['strictMode'] as bool? ?? false,
      doNotDisturbFilter: json['doNotDisturbFilter'] as int?,
    );
  }

  final String modeId;
  final DateTime startedAt;
  final Duration duration;
  final bool strictMode;
  final int? doNotDisturbFilter;

  DateTime get endsAt => startedAt.add(duration);

  Duration get remaining {
    final difference = endsAt.difference(DateTime.now());
    if (difference.isNegative) {
      return Duration.zero;
    }
    return difference;
  }

  bool get isExpired => endsAt.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => <String, dynamic>{
    'modeId': modeId,
    'startedAt': startedAt.toIso8601String(),
    'durationMs': duration.inMilliseconds,
    'strictMode': strictMode,
    if (doNotDisturbFilter != null) 'doNotDisturbFilter': doNotDisturbFilter,
  };

  ActiveModeSession copyWith({
    String? modeId,
    DateTime? startedAt,
    Duration? duration,
    bool? strictMode,
    int? doNotDisturbFilter,
  }) {
    return ActiveModeSession(
      modeId: modeId ?? this.modeId,
      startedAt: startedAt ?? this.startedAt,
      duration: duration ?? this.duration,
      strictMode: strictMode ?? this.strictMode,
      doNotDisturbFilter: doNotDisturbFilter ?? this.doNotDisturbFilter,
    );
  }
}
