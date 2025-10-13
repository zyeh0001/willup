import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:willup/features/alarm/models/mission_progress.dart';

part 'alarm_instance.freezed.dart';
part 'alarm_instance.g.dart';

/// Runtime state of alarm execution
enum AlarmState {
  scheduled, // Pending execution
  ringing, // Currently ringing
  pausedForMission, // User clicked "Start Mission", audio paused
  snoozed, // User snoozed
  dismissed, // Successfully completed
  expired, // Timeout/failure
}

@freezed
abstract class AlarmInstance with _$AlarmInstance {
  const factory AlarmInstance({
    required String instanceId, // UUID for this firing
    required String alarmId, // FK to Alarm
    required DateTime scheduledAt, // When it should fire
    DateTime? firedAt, // When it actually fired
    required AlarmState state, // Current execution state
    DateTime? snoozedUntil, // If snoozed, until when
    @Default([])
    List<MissionProgress> missionProgress, // Real-time mission tracking
    String? dismissalReason, // Why dismissed (success/timeout/manual)
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _AlarmInstance;

  factory AlarmInstance.fromJson(Map<String, dynamic> json) =>
      _$AlarmInstanceFromJson(json);
}
