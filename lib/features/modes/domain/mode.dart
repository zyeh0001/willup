import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';

import 'app_blocker_settings.dart';
import 'blocked_target.dart';
import 'permission_snapshot.dart';

const _uuid = Uuid();

enum ModeType { preSleep, focus, custom }

ModeType modeTypeFromString(String? value) {
  switch (value) {
    case 'preSleep':
      return ModeType.preSleep;
    case 'focus':
      return ModeType.focus;
    case 'custom':
    default:
      return ModeType.custom;
  }
}

String modeTypeToString(ModeType type) {
  switch (type) {
    case ModeType.preSleep:
      return 'preSleep';
    case ModeType.focus:
      return 'focus';
    case ModeType.custom:
      return 'custom';
  }
}

class ModeTimeOfDay {
  ModeTimeOfDay({required this.hour, required this.minute, required this.isAm});

  final int hour; // 1-12 format for UI
  final int minute;
  final bool isAm;

  factory ModeTimeOfDay.now() {
    final now = TimeOfDay.now();
    final isAm = now.hour < 12;
    final hour12 = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    return ModeTimeOfDay(hour: hour12, minute: now.minute, isAm: isAm);
  }

  factory ModeTimeOfDay.fromJson(Map<String, dynamic> json) {
    return ModeTimeOfDay(
      hour: json['hour'] as int? ?? 12,
      minute: json['minute'] as int? ?? 0,
      isAm: json['isAm'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'hour': hour,
    'minute': minute,
    'isAm': isAm,
  };

  int get hour24 {
    var value = hour % 12;
    if (!isAm) {
      value += 12;
    }
    return value;
  }

  TimeOfDay toTimeOfDay() => TimeOfDay(hour: hour24, minute: minute);

  ModeTimeOfDay copyWith({int? hour, int? minute, bool? isAm}) {
    return ModeTimeOfDay(
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      isAm: isAm ?? this.isAm,
    );
  }

  String format() {
    final twoDigitMinute = minute.toString().padLeft(2, '0');
    final suffix = isAm ? 'AM' : 'PM';
    final displayHour = hour == 0 ? 12 : hour;
    return '$displayHour:$twoDigitMinute $suffix';
  }
}

class ModeSchedule {
  ModeSchedule({
    required this.enabled,
    required this.daily,
    required this.days,
    required this.time,
  });

  final bool enabled;
  final bool daily;
  final List<int> days; // 0 = Sunday
  final ModeTimeOfDay time;

  factory ModeSchedule.disabled() {
    return ModeSchedule(
      enabled: false,
      daily: false,
      days: const [],
      time: ModeTimeOfDay(hour: 8, minute: 0, isAm: true),
    );
  }

  factory ModeSchedule.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return ModeSchedule.disabled();
    }
    return ModeSchedule(
      enabled: json['enabled'] as bool? ?? false,
      daily: json['daily'] as bool? ?? false,
      days: (json['days'] as List<dynamic>? ?? const <dynamic>[])
          .map((value) => value as int)
          .toList(),
      time: ModeTimeOfDay.fromJson(
        json['timeOfDay'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'daily': daily,
    'days': days,
    'timeOfDay': time.toJson(),
  };

  ModeSchedule copyWith({
    bool? enabled,
    bool? daily,
    List<int>? days,
    ModeTimeOfDay? time,
  }) {
    return ModeSchedule(
      enabled: enabled ?? this.enabled,
      daily: daily ?? this.daily,
      days: days ?? List<int>.from(this.days),
      time: time ?? this.time,
    );
  }

  bool get hasSelectedDays => daily || days.isNotEmpty;
}

class Mode {
  Mode({
    required this.id,
    required this.name,
    required this.type,
    required this.duration,
    required this.whiteNoise,
    this.whiteNoiseSound,
    this.whiteNoiseVolume = 0.8,
    this.externalMusicSource,
    required AppBlockerSettings appBlockerSettings,
    required this.doNotDisturb,
    required this.strictMode,
    required this.schedule,
    required this.isBuiltIn,
    required this.createdAt,
    required this.updatedAt,
  }) : appBlocker = appBlockerSettings,
       assert(
         !appBlockerSettings.enabled ||
             appBlockerSettings.blockedTargets.isNotEmpty,
         'App Blocker cannot be enabled without selections.',
       );

  final String id;
  final String name;
  final ModeType type;
  final Duration duration;
  final bool whiteNoise;
  final AlarmSound? whiteNoiseSound;
  final double whiteNoiseVolume; // 0.0 to 1.0
  final AlarmSound? externalMusicSource; // External music for mode sessions
  final AppBlockerSettings appBlocker;
  final bool doNotDisturb;
  final bool strictMode;
  final ModeSchedule schedule;
  final bool isBuiltIn;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get appBlockerEnabled => appBlocker.enabled;

  List<BlockedTarget> get blockedTargets => appBlocker.blockedTargets;

  List<String> get blockedPackages => blockedPackagesLegacy;

  List<String> get blockedPackagesLegacy => blockedTargets
      .where((BlockedTarget target) => target.type == BlockedTargetType.app)
      .map((BlockedTarget target) => target.id)
      .toList(growable: false);

  factory Mode.create({
    required String name,
    required ModeType type,
    required Duration duration,
    required bool whiteNoise,
    AlarmSound? whiteNoiseSound,
    double whiteNoiseVolume = 0.8,
    AlarmSound? externalMusicSource,
    AppBlockerSettings? appBlocker,
    required bool doNotDisturb,
    required bool strictMode,
    required ModeSchedule schedule,
    bool isBuiltIn = false,
  }) {
    final now = DateTime.now();
    return Mode(
      id: _uuid.v4(),
      name: name,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      externalMusicSource: externalMusicSource,
      appBlockerSettings: appBlocker ?? AppBlockerSettings.disabled(),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: schedule,
      isBuiltIn: isBuiltIn,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory Mode.fromJson(Map<String, dynamic> json) {
    return Mode(
      id: json['id'] as String? ?? _uuid.v4(),
      name: json['name'] as String? ?? 'Mode',
      type: modeTypeFromString(json['type'] as String?),
      duration: Duration(minutes: json['durationMinutes'] as int? ?? 30),
      whiteNoise: json['whiteNoise'] as bool? ?? false,
      whiteNoiseSound: json['whiteNoiseSound'] != null
          ? AlarmSound.fromJson(json['whiteNoiseSound'] as Map<String, dynamic>)
          : null,
      whiteNoiseVolume: (json['whiteNoiseVolume'] as num?)?.toDouble() ?? 0.8,
      externalMusicSource: json['externalMusicSource'] != null
          ? AlarmSound.fromJson(
              json['externalMusicSource'] as Map<String, dynamic>,
            )
          : null,
      appBlockerSettings: _parseAppBlocker(json),
      doNotDisturb: json['doNotDisturb'] as bool? ?? false,
      strictMode: json['strictMode'] as bool? ?? false,
      schedule: ModeSchedule.fromJson(
        json['schedule'] as Map<String, dynamic>?,
      ),
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': modeTypeToString(type),
    'durationMinutes': duration.inMinutes,
    'whiteNoise': whiteNoise,
    'whiteNoiseSound': whiteNoiseSound?.toJson(),
    'whiteNoiseVolume': whiteNoiseVolume,
    'externalMusicSource': externalMusicSource?.toJson(),
    'appBlocker': appBlocker.toJson(),
    // Legacy fields retained for backward compatibility with pre-AppBlockerSettings
    'appBlockerEnabled': appBlocker.enabled,
    'blockedPackages': blockedPackagesLegacy,
    'doNotDisturb': doNotDisturb,
    'strictMode': strictMode,
    'schedule': schedule.toJson(),
    'isBuiltIn': isBuiltIn,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  Mode copyWith({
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
    bool? appBlockerEnabled,
    List<String>? blockedPackages,
    bool? doNotDisturb,
    bool? strictMode,
    ModeSchedule? schedule,
    bool? isBuiltIn,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Mode(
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
      appBlockerSettings: _resolveAppBlockerCopy(
        current: this.appBlocker,
        appBlocker: appBlocker,
        legacyAppBlockerEnabled: appBlockerEnabled,
        legacyBlockedPackages: blockedPackages,
      ),
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
      strictMode: strictMode ?? this.strictMode,
      schedule: schedule ?? this.schedule,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String encode() => json.encode(toJson());

  static Mode decode(String source) =>
      Mode.fromJson(json.decode(source) as Map<String, dynamic>);
}

AppBlockerSettings _parseAppBlocker(Map<String, dynamic> json) {
  final dynamic raw = json['appBlocker'];
  if (raw is Map<String, dynamic>) {
    return AppBlockerSettings.fromJson(raw);
  }

  final bool enabled = json['appBlockerEnabled'] as bool? ?? false;
  final List<String> legacyPackages =
      (json['blockedPackages'] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic value) => value as String)
          .where((String value) => value.isNotEmpty)
          .toList();

  final List<BlockedTarget> targets = legacyPackages
      .map(_blockedTargetFromLegacyPackage)
      .toList();

  return AppBlockerSettings(
    enabled: enabled && targets.isNotEmpty,
    blockedTargets: targets,
    permissionState: PermissionSnapshot.initial(),
  );
}

AppBlockerSettings _resolveAppBlockerCopy({
  required AppBlockerSettings current,
  AppBlockerSettings? appBlocker,
  bool? legacyAppBlockerEnabled,
  List<String>? legacyBlockedPackages,
}) {
  AppBlockerSettings resolved = appBlocker ?? current;
  bool mutatedLegacy = false;

  if (legacyBlockedPackages != null) {
    final List<BlockedTarget> targets = legacyBlockedPackages
        .map(_blockedTargetFromLegacyPackage)
        .toList();
    resolved = resolved.copyWith(blockedTargets: targets);
    mutatedLegacy = true;
  }

  if (legacyAppBlockerEnabled != null) {
    resolved = resolved.copyWith(enabled: legacyAppBlockerEnabled);
    mutatedLegacy = true;
  }

  if (mutatedLegacy && appBlocker == null) {
    resolved = resolved.copyWith(lastSavedAt: DateTime.now());
  }

  return resolved;
}

BlockedTarget _blockedTargetFromLegacyPackage(String packageName) {
  return BlockedTarget(
    id: packageName,
    type: BlockedTargetType.app,
    label: packageName,
    addedByUser: true,
  );
}
