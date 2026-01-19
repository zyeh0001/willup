import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:willup/core/services/alarm_scheduler_service.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/services/next_trigger_calculator.dart';

Alarm _alarm({
  required RecurrenceRule recurrence,
  bool enabled = true,
}) {
  return Alarm(
    id: 'alarm-1',
    label: 'Test Alarm',
    timeLocal: const TimeLocal(hour: 7, minute: 30),
    timezone: 'America/New_York',
    recurrence: recurrence,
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
    updatedAt: DateTime.now(),
  );
}

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
  });

  test('returns null when alarm is disabled', () async {
    final alarm = _alarm(
      enabled: false,
      recurrence: RecurrenceRule.weekly(days: {1, 2, 3}),
    );

    final scheduled = await AlarmSchedulerService.scheduleAlarmFromModel(alarm);

    expect(scheduled, isNull);
  });

  test('returns null when one-time alarm is in the past', () async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final alarm = _alarm(
      recurrence: RecurrenceRule.oneTime(dateLocal: yesterday),
    );

    final scheduled = await AlarmSchedulerService.scheduleAlarmFromModel(alarm);

    expect(scheduled, isNull);
  });

  test('returns next trigger time for future one-time alarm', () async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final alarm = _alarm(
      recurrence: RecurrenceRule.oneTime(dateLocal: tomorrow),
    );

    final scheduled = await AlarmSchedulerService.scheduleAlarmFromModel(alarm);
    final expected = NextTriggerCalculator.calculateNext(alarm);

    expect(scheduled, isNotNull);
    expect(scheduled, equals(expected));
    expect(scheduled!.isAfter(DateTime.now()), isTrue);
  });
}
