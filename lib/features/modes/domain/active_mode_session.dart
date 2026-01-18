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

  /// Calculate remaining time and expiration status atomically
  /// to avoid race conditions between the two calculations.
  ({Duration remaining, bool isExpired}) get timeStatus {
    // If paused, use stored remaining time
    if (isPaused) {
      final remaining = pausedRemaining ?? Duration.zero;
      return (remaining: remaining, isExpired: remaining == Duration.zero);
    }

    // Use single time snapshot to avoid race condition
    final now = DateTime.now();
    final difference = endsAt.difference(now);

    if (difference.isNegative) {
      return (remaining: Duration.zero, isExpired: true);
    }
    return (remaining: difference, isExpired: false);
  }

  Duration get remaining => timeStatus.remaining;

  bool get isExpired => timeStatus.isExpired;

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

  /// Create a copy with updated fields.
  /// Use [clearPausedAt] and [clearPausedRemaining] to explicitly clear
  /// nullable fields (setting them to null).
  ActiveModeSession copyWith({
    String? modeId,
    DateTime? startedAt,
    Duration? duration,
    bool? strictMode,
    int? doNotDisturbFilter,
    DateTime? pausedAt,
    Duration? pausedRemaining,
    bool clearPausedAt = false,
    bool clearPausedRemaining = false,
    bool clearDoNotDisturbFilter = false,
  }) {
    return ActiveModeSession(
      modeId: modeId ?? this.modeId,
      startedAt: startedAt ?? this.startedAt,
      duration: duration ?? this.duration,
      strictMode: strictMode ?? this.strictMode,
      doNotDisturbFilter: clearDoNotDisturbFilter
          ? null
          : (doNotDisturbFilter ?? this.doNotDisturbFilter),
      pausedAt: clearPausedAt ? null : (pausedAt ?? this.pausedAt),
      pausedRemaining: clearPausedRemaining
          ? null
          : (pausedRemaining ?? this.pausedRemaining),
    );
  }
}
