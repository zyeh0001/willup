import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/mode.dart';

/// Draft model for editing modes before saving.
/// Provides mutable state with copyWith for form editing.
class ModeDraft {
  ModeDraft({
    required this.id,
    required this.name,
    required this.type,
    required this.duration,
    required this.whiteNoise,
    this.whiteNoiseSound,
    this.whiteNoiseVolume = 0.8,
    this.externalMusicSource,
    required this.appBlocker,
    required this.doNotDisturb,
    required this.strictMode,
    required this.schedule,
    required this.isBuiltIn,
    required this.createdAt,
    required this.updatedAt,
    required this.isNew,
  });

  final String id;
  final String name;
  final ModeType type;
  final Duration duration;
  final bool whiteNoise;
  final AlarmSound? whiteNoiseSound;
  final double whiteNoiseVolume;
  final AlarmSound? externalMusicSource;
  final AppBlockerSettings appBlocker;
  final bool doNotDisturb;
  final bool strictMode;
  final ModeSchedule schedule;
  final bool isBuiltIn;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isNew;

  factory ModeDraft.fromMode(Mode mode, {required bool isNew}) {
    return ModeDraft(
      id: mode.id,
      name: mode.name,
      type: mode.type,
      duration: mode.duration,
      whiteNoise: mode.whiteNoise,
      whiteNoiseSound: mode.whiteNoiseSound,
      whiteNoiseVolume: mode.whiteNoiseVolume,
      externalMusicSource: mode.externalMusicSource,
      appBlocker: mode.appBlocker.copyWith(),
      doNotDisturb: mode.doNotDisturb,
      strictMode: mode.strictMode,
      schedule: mode.schedule,
      isBuiltIn: mode.isBuiltIn,
      createdAt: mode.createdAt,
      updatedAt: mode.updatedAt,
      isNew: isNew,
    );
  }

  Mode toMode() {
    return Mode(
      id: id,
      name: name,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      externalMusicSource: externalMusicSource,
      appBlockerSettings: appBlocker.copyWith(
        blockedTargets: appBlocker.blockedTargets
            .map((target) => target.copyWith())
            .toList(),
      ),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: schedule,
      isBuiltIn: isBuiltIn,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Mode toModePreservingTimestamps() {
    return Mode(
      id: id,
      name: name,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      externalMusicSource: externalMusicSource,
      appBlockerSettings: appBlocker.copyWith(
        blockedTargets: appBlocker.blockedTargets
            .map((target) => target.copyWith())
            .toList(),
      ),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: schedule,
      isBuiltIn: isBuiltIn,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  ModeDraft copyWith({
    String? id,
    String? name,
    ModeType? type,
    Duration? duration,
    bool? whiteNoise,
    AlarmSound? whiteNoiseSound,
    bool clearWhiteNoiseSound = false,
    double? whiteNoiseVolume,
    AlarmSound? externalMusicSource,
    bool clearExternalMusicSource = false,
    AppBlockerSettings? appBlocker,
    bool? doNotDisturb,
    bool? strictMode,
    ModeSchedule? schedule,
    bool? isBuiltIn,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isNew,
  }) {
    return ModeDraft(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      duration: duration ?? this.duration,
      whiteNoise: whiteNoise ?? this.whiteNoise,
      whiteNoiseSound: clearWhiteNoiseSound
          ? null
          : (whiteNoiseSound ?? this.whiteNoiseSound),
      whiteNoiseVolume: whiteNoiseVolume ?? this.whiteNoiseVolume,
      externalMusicSource: clearExternalMusicSource
          ? null
          : (externalMusicSource ?? this.externalMusicSource),
      appBlocker:
          appBlocker ??
          this.appBlocker.copyWith(
            blockedTargets: this.appBlocker.blockedTargets
                .map((target) => target.copyWith())
                .toList(),
          ),
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
      strictMode: strictMode ?? this.strictMode,
      schedule: schedule ?? this.schedule,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isNew: isNew ?? this.isNew,
    );
  }
}
