import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/services/active_alarm_resolver.dart';

Alarm _alarm({
  required String id,
  required DateTime? nextTriggerAtLocal,
  bool enabled = true,
}) {
  return Alarm(
    id: id,
    label: 'Alarm $id',
    timeLocal: const TimeLocal(hour: 7, minute: 0),
    timezone: 'America/New_York',
    recurrence: const RecurrenceRule.weekly(days: {1, 2, 3}),
    enabled: enabled,
    snooze: const SnoozeConfig(
      enabled: true,
      intervalMinutes: 5,
      maxCount: 3,
    ),
    volumeRamp: const VolumeRamp(enabled: false),
    vibration: const VibrationConfig(enabled: true),
    sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
    missions: const <MissionRequirement>[],
    nextTriggerAtLocal: nextTriggerAtLocal,
    updatedAt: DateTime.now(),
  );
}

void main() {
  test('prefers earliest overdue alarm when resolving by schedule', () {
    final now = DateTime.now();
    final alarms = [
      _alarm(
        id: 'overdue-later',
        nextTriggerAtLocal: now.subtract(const Duration(minutes: 5)),
      ),
      _alarm(
        id: 'overdue-earlier',
        nextTriggerAtLocal: now.subtract(const Duration(minutes: 15)),
      ),
      _alarm(
        id: 'upcoming',
        nextTriggerAtLocal: now.add(const Duration(minutes: 30)),
      ),
    ];

    final resolved = ActiveAlarmResolver(alarms).resolveByScheduleOnly();

    expect(resolved?.id, equals('overdue-earlier'));
  });

  test('falls back to earliest upcoming alarm when none are overdue', () {
    final now = DateTime.now();
    final alarms = [
      _alarm(
        id: 'later',
        nextTriggerAtLocal: now.add(const Duration(minutes: 40)),
      ),
      _alarm(
        id: 'soonest',
        nextTriggerAtLocal: now.add(const Duration(minutes: 10)),
      ),
    ];

    final resolved = ActiveAlarmResolver(alarms).resolveByScheduleOnly();

    expect(resolved?.id, equals('soonest'));
  });

  test('ignores disabled alarms when resolving by schedule', () {
    final now = DateTime.now();
    final alarms = [
      _alarm(
        id: 'disabled-overdue',
        nextTriggerAtLocal: now.subtract(const Duration(minutes: 10)),
        enabled: false,
      ),
      _alarm(
        id: 'enabled-overdue',
        nextTriggerAtLocal: now.subtract(const Duration(minutes: 5)),
      ),
    ];

    final resolved = ActiveAlarmResolver(alarms).resolveByScheduleOnly();

    expect(resolved?.id, equals('enabled-overdue'));
  });
}
