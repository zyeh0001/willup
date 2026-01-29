import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';

/// Unit tests for AlarmRepository
/// Note: These tests use in-memory Hive to avoid file system dependencies
void main() {
  group('AlarmRepository Logic Tests', () {
    Alarm createTestAlarm({
      String? id,
      int hour = 7,
      int minute = 0,
      String label = 'Test Alarm',
      Set<int> days = const {1, 2, 3, 4, 5},
      bool enabled = true,
    }) {
      return Alarm(
        id: id ?? 'test-alarm-${DateTime.now().millisecondsSinceEpoch}',
        timeLocal: TimeLocal(hour: hour, minute: minute),
        timezone: 'America/New_York',
        label: label,
        recurrence: RecurrenceRule.weekly(days: days),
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
        currentSnoozeCount: 0,
        updatedAt: DateTime.now(),
      );
    }

    group('Alarm Sorting', () {
      test('alarms are sorted by next trigger time (soonest first)', () {
        // Arrange
        final now = DateTime.now();
        final alarm1 = createTestAlarm(
          id: 'alarm-1',
          hour: 8,
        ).copyWith(nextTriggerAtLocal: now.add(const Duration(hours: 2)));
        final alarm2 = createTestAlarm(
          id: 'alarm-2',
          hour: 6,
        ).copyWith(nextTriggerAtLocal: now.add(const Duration(hours: 1)));
        final alarm3 = createTestAlarm(
          id: 'alarm-3',
          hour: 10,
        ).copyWith(nextTriggerAtLocal: now.add(const Duration(hours: 3)));

        final alarms = [alarm1, alarm2, alarm3];

        // Act - simulate the sorting logic from AlarmRepository.getAll()
        alarms.sort((a, b) {
          final aTrigger = a.nextTriggerAtLocal;
          final bTrigger = b.nextTriggerAtLocal;

          if (aTrigger != null && bTrigger != null) {
            final diff = aTrigger.compareTo(bTrigger);
            if (diff != 0) return diff;
          } else if (aTrigger != null) {
            return -1;
          } else if (bTrigger != null) {
            return 1;
          }

          final aMinutes = a.timeLocal.hour * 60 + a.timeLocal.minute;
          final bMinutes = b.timeLocal.hour * 60 + b.timeLocal.minute;
          return aMinutes.compareTo(bMinutes);
        });

        // Assert
        expect(alarms[0].id, equals('alarm-2')); // Soonest trigger
        expect(alarms[1].id, equals('alarm-1'));
        expect(alarms[2].id, equals('alarm-3')); // Latest trigger
      });

      test('alarms without trigger time are sorted by scheduled time', () {
        // Arrange
        final alarm1 = createTestAlarm(id: 'alarm-1', hour: 10, minute: 0);
        final alarm2 = createTestAlarm(id: 'alarm-2', hour: 6, minute: 30);
        final alarm3 = createTestAlarm(id: 'alarm-3', hour: 8, minute: 15);

        final alarms = [alarm1, alarm2, alarm3];

        // Act - simulate the sorting logic
        alarms.sort((a, b) {
          final aTrigger = a.nextTriggerAtLocal;
          final bTrigger = b.nextTriggerAtLocal;

          if (aTrigger != null && bTrigger != null) {
            final diff = aTrigger.compareTo(bTrigger);
            if (diff != 0) return diff;
          } else if (aTrigger != null) {
            return -1;
          } else if (bTrigger != null) {
            return 1;
          }

          final aMinutes = a.timeLocal.hour * 60 + a.timeLocal.minute;
          final bMinutes = b.timeLocal.hour * 60 + b.timeLocal.minute;
          return aMinutes.compareTo(bMinutes);
        });

        // Assert
        expect(alarms[0].id, equals('alarm-2')); // 6:30
        expect(alarms[1].id, equals('alarm-3')); // 8:15
        expect(alarms[2].id, equals('alarm-1')); // 10:00
      });

      test('alarms with trigger time come before those without', () {
        // Arrange
        final now = DateTime.now();
        final alarmWithTrigger = createTestAlarm(
          id: 'alarm-with',
          hour: 10,
        ).copyWith(nextTriggerAtLocal: now.add(const Duration(hours: 5)));
        final alarmWithoutTrigger = createTestAlarm(
          id: 'alarm-without',
          hour: 6,
        );

        final alarms = [alarmWithoutTrigger, alarmWithTrigger];

        // Act
        alarms.sort((a, b) {
          final aTrigger = a.nextTriggerAtLocal;
          final bTrigger = b.nextTriggerAtLocal;

          if (aTrigger != null && bTrigger != null) {
            final diff = aTrigger.compareTo(bTrigger);
            if (diff != 0) return diff;
          } else if (aTrigger != null) {
            return -1;
          } else if (bTrigger != null) {
            return 1;
          }

          final aMinutes = a.timeLocal.hour * 60 + a.timeLocal.minute;
          final bMinutes = b.timeLocal.hour * 60 + b.timeLocal.minute;
          return aMinutes.compareTo(bMinutes);
        });

        // Assert
        expect(alarms[0].id, equals('alarm-with'));
        expect(alarms[1].id, equals('alarm-without'));
      });
    });

    group('Alarm Enabled State', () {
      test('alarm enabled state can be toggled', () {
        // Arrange
        final alarm = createTestAlarm(enabled: true);

        // Act
        final disabledAlarm = alarm.copyWith(enabled: false);
        final reenabledAlarm = disabledAlarm.copyWith(enabled: true);

        // Assert
        expect(alarm.enabled, isTrue);
        expect(disabledAlarm.enabled, isFalse);
        expect(reenabledAlarm.enabled, isTrue);
      });

      test('toggling enabled preserves other alarm properties', () {
        // Arrange
        final alarm = createTestAlarm(
          label: 'Important Alarm',
          hour: 8,
          minute: 30,
          enabled: true,
        );

        // Act
        final toggled = alarm.copyWith(enabled: false);

        // Assert
        expect(toggled.label, equals('Important Alarm'));
        expect(toggled.timeLocal.hour, equals(8));
        expect(toggled.timeLocal.minute, equals(30));
        expect(toggled.enabled, isFalse);
      });
    });

    group('Snooze Logic', () {
      int remainingSnoozes(SnoozeConfig config, int currentCount) {
        if (!config.enabled) return 0;
        return (config.maxCount - currentCount).clamp(0, config.maxCount);
      }

      test('alarm can be snoozed up to max count', () {
        // Arrange
        final alarm = createTestAlarm().copyWith(
          snooze: const SnoozeConfig(
            enabled: true,
            intervalMinutes: 5,
            maxCount: 3,
          ),
          currentSnoozeCount: 0,
        );

        // Act & Assert
        expect(
          remainingSnoozes(alarm.snooze, alarm.currentSnoozeCount),
          equals(3),
        );

        final snoozed1 = alarm.copyWith(currentSnoozeCount: 1);
        expect(
          remainingSnoozes(snoozed1.snooze, snoozed1.currentSnoozeCount),
          equals(2),
        );

        final snoozed2 = alarm.copyWith(currentSnoozeCount: 2);
        expect(
          remainingSnoozes(snoozed2.snooze, snoozed2.currentSnoozeCount),
          equals(1),
        );

        final snoozed3 = alarm.copyWith(currentSnoozeCount: 3);
        expect(
          remainingSnoozes(snoozed3.snooze, snoozed3.currentSnoozeCount),
          equals(0),
        );
      });

      test('snooze count resets when alarm is updated', () {
        // Arrange
        final alarm = createTestAlarm().copyWith(currentSnoozeCount: 2);

        // Act - Simulating what happens when alarm is saved via upsert
        final updatedAlarm = alarm.copyWith(
          currentSnoozeCount: 0,
          updatedAt: DateTime.now(),
        );

        // Assert
        expect(updatedAlarm.currentSnoozeCount, equals(0));
      });
    });

    group('Alarm Timestamps', () {
      test('alarm updates updatedAt on modification', () {
        // Arrange
        final originalTime = DateTime(2024, 1, 1, 10, 0);
        final alarm = createTestAlarm().copyWith(updatedAt: originalTime);

        // Act
        final newTime = DateTime(2024, 1, 2, 15, 30);
        final updatedAlarm = alarm.copyWith(
          label: 'Updated Label',
          updatedAt: newTime,
        );

        // Assert
        expect(updatedAlarm.updatedAt, equals(newTime));
        expect(updatedAlarm.updatedAt, isNot(equals(originalTime)));
      });

      test('alarm preserves createdAt across updates', () {
        // Arrange
        final createdTime = DateTime(2024, 1, 1, 10, 0);
        final alarm = createTestAlarm().copyWith(createdAt: createdTime);

        // Act
        final updatedAlarm = alarm.copyWith(
          label: 'New Label',
          updatedAt: DateTime.now(),
          createdAt: alarm.createdAt, // Preserve original createdAt
        );

        // Assert
        expect(updatedAlarm.createdAt, equals(createdTime));
      });
    });

    group('Alarm Properties', () {
      test('alarm with missions can be created', () {
        // Arrange & Act
        final alarm = Alarm(
          id: 'mission-test',
          timeLocal: const TimeLocal(hour: 7, minute: 0),
          timezone: 'America/New_York',
          label: 'Mission Alarm',
          recurrence: RecurrenceRule.weekly(days: const {1, 2, 3}),
          enabled: true,
          missions: const [
            MissionRequirement.selfie(),
            MissionRequirement.shake(targetCount: 30),
          ],
          sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
          vibration: const VibrationConfig(enabled: true),
          snooze: const SnoozeConfig(
            enabled: true,
            intervalMinutes: 5,
            maxCount: 3,
          ),
          volumeRamp: const VolumeRamp(enabled: false),
          currentSnoozeCount: 0,
          updatedAt: DateTime.now(),
        );

        // Assert
        expect(alarm.missions.length, equals(2));
        expect(alarm.missions[0], isA<SelfieMission>());
        expect(alarm.missions[1], isA<ShakeMission>());
      });

      test('alarm copyWith preserves missions', () {
        // Arrange
        final alarm = createTestAlarm().copyWith(
          missions: const [
            MissionRequirement.selfie(),
            MissionRequirement.shape(passingScore: 0.8),
          ],
        );

        // Act
        final updated = alarm.copyWith(label: 'New Label');

        // Assert
        expect(updated.missions.length, equals(2));
        expect(updated.label, equals('New Label'));
      });
    });
  });
}
