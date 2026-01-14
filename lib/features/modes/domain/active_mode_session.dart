class ActiveModeSession {
  const ActiveModeSession({
    required this.modeId,
    required this.startedAt,
    required this.duration,
    required this.strictMode,
    this.doNotDisturbFilter,
    this.pausedAt,
    this.pausedRemaining,
  });

  factory ActiveModeSession.fromJson(Map<String, dynamic> json) {
    return ActiveModeSession(
      modeId: json['modeId'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      duration: Duration(milliseconds: json['durationMs'] as int? ?? 0),
      strictMode: json['strictMode'] as bool? ?? false,
      doNotDisturbFilter: json['doNotDisturbFilter'] as int?,
      pausedAt: json['pausedAt'] != null
          ? DateTime.parse(json['pausedAt'] as String)
          : null,
      pausedRemaining: json['pausedRemainingMs'] != null
          ? Duration(milliseconds: json['pausedRemainingMs'] as int)
          : null,
    );
  }

  final String modeId;
  final DateTime startedAt;
  final Duration duration;
  final bool strictMode;
  final int? doNotDisturbFilter;
  final DateTime? pausedAt;
  final Duration? pausedRemaining;

  bool get isPaused => pausedAt != null && pausedRemaining != null;

  DateTime get endsAt => startedAt.add(duration);

  Duration get remaining {
    // If paused, return the stored remaining time
    if (isPaused) {
      return pausedRemaining ?? Duration.zero;
    }

    // Otherwise calculate from endsAt
    final difference = endsAt.difference(DateTime.now());
    if (difference.isNegative) {
      return Duration.zero;
    }
    return difference;
  }

  bool get isExpired {
    // If paused, check if pausedRemaining is zero
    if (isPaused) {
      return pausedRemaining == Duration.zero;
    }
    return endsAt.isBefore(DateTime.now());
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'modeId': modeId,
    'startedAt': startedAt.toIso8601String(),
    'durationMs': duration.inMilliseconds,
    'strictMode': strictMode,
    if (doNotDisturbFilter != null) 'doNotDisturbFilter': doNotDisturbFilter,
    if (pausedAt != null) 'pausedAt': pausedAt!.toIso8601String(),
    if (pausedRemaining != null)
      'pausedRemainingMs': pausedRemaining!.inMilliseconds,
  };

  ActiveModeSession copyWith({
    String? modeId,
    DateTime? startedAt,
    Duration? duration,
    bool? strictMode,
    int? doNotDisturbFilter,
    DateTime? pausedAt,
    Duration? pausedRemaining,
  }) {
    return ActiveModeSession(
      modeId: modeId ?? this.modeId,
      startedAt: startedAt ?? this.startedAt,
      duration: duration ?? this.duration,
      strictMode: strictMode ?? this.strictMode,
      doNotDisturbFilter: doNotDisturbFilter ?? this.doNotDisturbFilter,
      pausedAt: pausedAt ?? this.pausedAt,
      pausedRemaining: pausedRemaining ?? this.pausedRemaining,
    );
  }
}
