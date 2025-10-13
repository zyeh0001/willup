import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';

part 'alarm.freezed.dart';
part 'alarm.g.dart';

@freezed
abstract class Alarm with _$Alarm {
  const factory Alarm({
    required String id, // UUID
    required String label, // User-defined alarm name
    required TimeLocal timeLocal, // {hour, minute} local time
    required String timezone, // IANA string (e.g., "Australia/Melbourne")
    required RecurrenceRule recurrence, // One-time or weekly pattern
    required bool enabled, // Active/inactive state
    required SnoozeConfig snooze, // {enabled, interval, maxCount}
    required VolumeRamp
    volumeRamp, // {enabled, startVolume, maxVolume, duration}
    required VibrationConfig vibration, // {enabled, patternMs[], intensity}
    required AlarmSound sound, // System/asset/file union
    required List<MissionRequirement> missions, // Max 3 missions
    DateTime? nextTriggerAtLocal, // Next scheduled time (indexed)
    DateTime? lastTriggerAtLocal, // Last fire time
    @Default(0) int currentSnoozeCount, // Tracks snoozes for current trigger
    @Default(1) int schemaVersion, // Versioning for migrations
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt, // Soft delete support
  }) = _Alarm;

  factory Alarm.fromJson(Map<String, dynamic> json) => _$AlarmFromJson(json);
}
