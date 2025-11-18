import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();
const _unset = Object();

/// Represents a sleep timer session with duration, audio settings, and state
class SleepTimer {
  const SleepTimer({
    required this.id,
    required this.duration,
    this.startedAt,
    required this.playWhiteNoise,
    this.whiteNoiseSound,
    this.whiteNoiseVolume = 0.8,
    this.tick = 0,
  });

  final String id;
  final Duration duration;
  final DateTime? startedAt;
  final bool playWhiteNoise;
  final AlarmSound? whiteNoiseSound;
  final double whiteNoiseVolume; // 0.0 to 1.0
  final int tick;

  /// Creates a new sleep timer with default values
  factory SleepTimer.create({
    required Duration duration,
    bool playWhiteNoise = false,
    AlarmSound? whiteNoiseSound,
    double whiteNoiseVolume = 0.8,
  }) {
    return SleepTimer(
      id: _uuid.v4(),
      duration: duration,
      startedAt: null,
      playWhiteNoise: playWhiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      tick: 0,
    );
  }

  /// Creates an idle timer (not started)
  factory SleepTimer.idle() {
    return SleepTimer(
      id: _uuid.v4(),
      duration: const Duration(hours: 1),
      startedAt: null,
      playWhiteNoise: false,
      whiteNoiseSound: null,
      whiteNoiseVolume: 0.8,
      tick: 0,
    );
  }

  /// Whether the timer is currently running
  bool get isActive => startedAt != null;

  /// Time remaining in the timer
  Duration get remaining {
    if (!isActive) return duration;
    final now = DateTime.now();
    final endTime = startedAt!.add(duration);
    final diff = endTime.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Time elapsed since timer started
  Duration get elapsed {
    if (!isActive) return Duration.zero;
    final now = DateTime.now();
    final diff = now.difference(startedAt!);
    return diff > duration ? duration : diff;
  }

  /// Progress of timer from 0.0 (start) to 1.0 (complete)
  double get progress {
    if (!isActive) return 0.0;
    if (duration.inMilliseconds == 0) return 1.0;
    final elapsedMs = elapsed.inMilliseconds;
    final durationMs = duration.inMilliseconds;
    final prog = elapsedMs / durationMs;
    return prog.clamp(0.0, 1.0);
  }

  /// Whether the timer has completed
  bool get isComplete => isActive && remaining == Duration.zero;

  /// Creates a copy of this timer with updated values
  SleepTimer copyWith({
    String? id,
    Duration? duration,
    Object? startedAt = _unset,
    bool? playWhiteNoise,
    Object? whiteNoiseSound = _unset,
    double? whiteNoiseVolume,
    int? tick,
  }) {
    return SleepTimer(
      id: id ?? this.id,
      duration: duration ?? this.duration,
      startedAt: identical(startedAt, _unset)
          ? this.startedAt
          : startedAt as DateTime?,
      playWhiteNoise: playWhiteNoise ?? this.playWhiteNoise,
      whiteNoiseSound: identical(whiteNoiseSound, _unset)
          ? this.whiteNoiseSound
          : whiteNoiseSound as AlarmSound?,
      whiteNoiseVolume: whiteNoiseVolume ?? this.whiteNoiseVolume,
      tick: tick ?? this.tick,
    );
  }

  /// Converts to JSON for serialization
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'durationMinutes': duration.inMinutes,
      'startedAt': startedAt?.toIso8601String(),
      'playWhiteNoise': playWhiteNoise,
      'whiteNoiseSound': whiteNoiseSound?.toJson(),
      'whiteNoiseVolume': whiteNoiseVolume,
      'tick': tick,
    };
  }

  /// Creates from JSON
  factory SleepTimer.fromJson(Map<String, dynamic> json) {
    return SleepTimer(
      id: json['id'] as String? ?? _uuid.v4(),
      duration: Duration(minutes: json['durationMinutes'] as int? ?? 60),
      startedAt: json['startedAt'] != null
          ? DateTime.tryParse(json['startedAt'] as String)
          : null,
      playWhiteNoise: json['playWhiteNoise'] as bool? ?? false,
      whiteNoiseSound: json['whiteNoiseSound'] != null
          ? AlarmSound.fromJson(json['whiteNoiseSound'] as Map<String, dynamic>)
          : null,
      whiteNoiseVolume: (json['whiteNoiseVolume'] as num?)?.toDouble() ?? 0.8,
      tick: json['tick'] as int? ?? 0,
    );
  }

  @override
  String toString() {
    return 'SleepTimer(id: $id, duration: ${duration.inMinutes}min, '
        'isActive: $isActive, remaining: ${remaining.inMinutes}min)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SleepTimer &&
        other.id == id &&
        other.duration == duration &&
        other.startedAt == startedAt &&
        other.playWhiteNoise == playWhiteNoise &&
        other.whiteNoiseSound == whiteNoiseSound &&
        other.whiteNoiseVolume == whiteNoiseVolume &&
        other.tick == tick;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      duration,
      startedAt,
      playWhiteNoise,
      whiteNoiseSound,
      whiteNoiseVolume,
      tick,
    );
  }
}
