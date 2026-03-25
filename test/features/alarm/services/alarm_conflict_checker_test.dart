import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/services/alarm_conflict_checker.dart';

void main() {
  group('AlarmConflictChecker', () {
    Alarm createTestAlarm({
      required String id,
      required DateTime nextTriggerAtLocal,
      bool enabled = true,
      String label = 'Test Alarm',
    }) {
      return Alarm(
        id: id,
        timeLocal: TimeLocal(
          hour: nextTriggerAtLocal.hour,
          minute: nextTriggerAtLocal.minute,
        ),
        timezone: 'America/New_York',
        label: label,
        recurrence: const RecurrenceRule.weekly(days: {1, 2, 3, 4, 5}),
        enabled: enabled,
        missions: const [],
        sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
        vibration: const VibrationConfig(enabled: true),
        snooze: const SnoozeConfig(
          enabled: true,
          intervalMinutes: 5,
          maxCount: 3,
        ),
        volumeRamp: const VolumeRamp(enabled: false),
        nextTriggerAtLocal: nextTriggerAtLocal,
        updatedAt: DateTime.now(),
      );
    }

    group('findConflictingAlarm', () {
      test('returns null when no alarms exist', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final alarms = <Alarm>[];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNull);
      });

      test('returns null when no conflict exists', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final alarms = [
          createTestAlarm(
            id: 'alarm-1',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 8, 0), // 1 hour later
          ),
          createTestAlarm(
            id: 'alarm-2',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 6, 0), // 1 hour earlier
          ),
        ];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNull);
      });

      test('finds conflict at exact same time', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final conflictingAlarm = createTestAlarm(
          id: 'alarm-conflict',
          nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 0),
          label: 'Conflicting Alarm',
        );
        final alarms = [
          conflictingAlarm,
          createTestAlarm(
            id: 'alarm-other',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 8, 0),
          ),
        ];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNotNull);
        expect(conflict!.id, equals('alarm-conflict'));
      });

      test('finds conflict within +1 minute window', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final conflictingAlarm = createTestAlarm(
          id: 'alarm-conflict',
          nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 0, 30), // 30 seconds later
          label: 'Almost Same Time',
        );
        final alarms = [conflictingAlarm];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNotNull);
        expect(conflict!.id, equals('alarm-conflict'));
      });

      test('finds conflict within -1 minute window', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final conflictingAlarm = createTestAlarm(
          id: 'alarm-conflict',
          nextTriggerAtLocal: DateTime(2024, 1, 15, 6, 59, 30), // 30 seconds before
          label: 'Just Before',
        );
        final alarms = [conflictingAlarm];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNotNull);
        expect(conflict!.id, equals('alarm-conflict'));
      });

      test('returns null for alarm exactly at boundary (+1 minute)', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final alarms = [
          createTestAlarm(
            id: 'alarm-boundary',
            // Exactly 1 minute later - should NOT conflict
            // (window is exclusive: isAfter(windowStart) && isBefore(windowEnd))
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 1),
          ),
        ];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNull);
      });

      test('excludes alarm with excludeId', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final alarms = [
          createTestAlarm(
            id: 'alarm-self',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 0),
          ),
        ];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
          excludeId: 'alarm-self',
        );

        // Assert
        expect(conflict, isNull);
      });

      test('ignores disabled alarms', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        final alarms = [
          createTestAlarm(
            id: 'alarm-disabled',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 0),
            enabled: false,
          ),
        ];

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          alarms,
        );

        // Assert
        expect(conflict, isNull);
      });

      test('ignores alarms without trigger time', () {
        // Arrange
        final triggerTime = DateTime(2024, 1, 15, 7, 0);
        // Create alarm without nextTriggerAtLocal
        final alarmWithoutTrigger = Alarm(
          id: 'alarm-no-trigger',
          timeLocal: const TimeLocal(hour: 7, minute: 0),
          timezone: 'America/New_York',
          label: 'No Trigger',
          recurrence: const RecurrenceRule.weekly(days: {1, 2, 3, 4, 5}),
          enabled: true,
          missions: const [],
          sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
          vibration: const VibrationConfig(enabled: true),
          snooze: const SnoozeConfig(
            enabled: true,
            intervalMinutes: 5,
            maxCount: 3,
          ),
          volumeRamp: const VolumeRamp(enabled: false),
          nextTriggerAtLocal: null, // No trigger time
          updatedAt: DateTime.now(),
        );

        // Act
        final conflict = AlarmConflictChecker.findConflictingAlarm(
          triggerTime,
          [alarmWithoutTrigger],
        );

        // Assert
        expect(conflict, isNull);
      });
    });

    group('adjustSnoozeTimeForConflict', () {
      test('returns original time when no conflict', () {
        // Arrange
        final snoozeTime = DateTime(2024, 1, 15, 7, 5);
        final alarms = <Alarm>[];

        // Act
        final adjusted = AlarmConflictChecker.adjustSnoozeTimeForConflict(
          snoozeTime,
          alarms,
          'current-alarm-id',
        );

        // Assert
        expect(adjusted, equals(snoozeTime));
      });

      test('offsets by 1 minute when conflict detected', () {
        // Arrange
        final snoozeTime = DateTime(2024, 1, 15, 7, 5);
        final alarms = [
          createTestAlarm(
            id: 'other-alarm',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 5),
          ),
        ];

        // Act
        final adjusted = AlarmConflictChecker.adjustSnoozeTimeForConflict(
          snoozeTime,
          alarms,
          'current-alarm-id',
        );

        // Assert
        expect(adjusted, equals(DateTime(2024, 1, 15, 7, 6)));
      });

      test('offsets multiple times for cascading conflicts', () {
        // Arrange
        final snoozeTime = DateTime(2024, 1, 15, 7, 5);
        final alarms = [
          createTestAlarm(
            id: 'alarm-1',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 5),
          ),
          createTestAlarm(
            id: 'alarm-2',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 6),
          ),
          createTestAlarm(
            id: 'alarm-3',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 7),
          ),
        ];

        // Act
        final adjusted = AlarmConflictChecker.adjustSnoozeTimeForConflict(
          snoozeTime,
          alarms,
          'current-alarm-id',
        );

        // Assert - should skip 7:05, 7:06, 7:07 and land on 7:08
        expect(adjusted, equals(DateTime(2024, 1, 15, 7, 8)));
      });

      test('stops after 5 attempts even if still conflicting', () {
        // Arrange
        final snoozeTime = DateTime(2024, 1, 15, 7, 0);
        final alarms = List.generate(
          10,
          (i) => createTestAlarm(
            id: 'alarm-$i',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, i),
          ),
        );

        // Act
        final adjusted = AlarmConflictChecker.adjustSnoozeTimeForConflict(
          snoozeTime,
          alarms,
          'current-alarm-id',
        );

        // Assert - should try 5 times and stop
        expect(adjusted, equals(DateTime(2024, 1, 15, 7, 5)));
      });

      test('excludes current alarm from conflict detection', () {
        // Arrange
        final snoozeTime = DateTime(2024, 1, 15, 7, 5);
        final alarms = [
          createTestAlarm(
            id: 'current-alarm-id',
            nextTriggerAtLocal: DateTime(2024, 1, 15, 7, 5),
          ),
        ];

        // Act
        final adjusted = AlarmConflictChecker.adjustSnoozeTimeForConflict(
          snoozeTime,
          alarms,
          'current-alarm-id',
        );

        // Assert - should not conflict with itself
        expect(adjusted, equals(snoozeTime));
      });
    });
  });
}
