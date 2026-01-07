import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';

/// Unit tests for Alarm model validation and business logic
void main() {
  group('Alarm Model Tests', () {
    Alarm _createTestAlarm({
      String? id,
      int hour = 7,
      int minute = 0,
      String label = 'Test Alarm',
      Set<int> days = const {1, 2, 3, 4, 5},
      bool enabled = true,
      List<MissionRequirement> missions = const [],
      bool snoozeEnabled = true,
      int snoozeInterval = 5,
      int maxSnoozeCount = 3,
      int currentSnoozeCount = 0,
    }) {
      return Alarm(
        id: id ?? 'test-alarm-${DateTime.now().millisecondsSinceEpoch}',
        timeLocal: TimeLocal(hour: hour, minute: minute),
        timezone: 'America/New_York',
        label: label,
        recurrence: RecurrenceRule.weekly(days: days),
        enabled: enabled,
        missions: missions,
        sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
        vibration: const VibrationConfig(enabled: true),
        snooze: SnoozeConfig(
          enabled: snoozeEnabled,
          intervalMinutes: snoozeInterval,
          maxCount: maxSnoozeCount,
        ),
        volumeRamp: const VolumeRamp(enabled: false),
        currentSnoozeCount: currentSnoozeCount,
        updatedAt: DateTime.now(),
      );
    }

    test('creates alarm with valid data', () {
      // Arrange & Act
      final alarm = _createTestAlarm(
        hour: 7,
        minute: 30,
        label: 'Morning Alarm',
      );

      // Assert
      expect(alarm.timeLocal.hour, equals(7));
      expect(alarm.timeLocal.minute, equals(30));
      expect(alarm.label, equals('Morning Alarm'));
      expect(alarm.enabled, isTrue);
    });

    test('alarm can have up to 3 missions', () {
      // Arrange & Act
      final alarm = _createTestAlarm(
        missions: const [
          MissionRequirement.selfie(),
          MissionRequirement.shake(targetCount: 50),
          MissionRequirement.shape(
            eligibleShapes: [ShapeType.circle],
            passingScore: 0.7,
          ),
        ],
      );

      // Assert
      expect(alarm.missions.length, equals(3));
      expect(alarm.missions[0], isA<MissionRequirement>());
      expect(alarm.missions[1], isA<MissionRequirement>());
      expect(alarm.missions[2], isA<MissionRequirement>());
    });

    test('alarm can have no missions', () {
      // Arrange & Act
      final alarm = _createTestAlarm(missions: const []);

      // Assert
      expect(alarm.missions, isEmpty);
    });

    test('alarm with missions returns correct hasMissions flag', () {
      // Arrange
      final alarmWithMissions = _createTestAlarm(
        missions: const [MissionRequirement.selfie()],
      );
      final alarmWithoutMissions = _createTestAlarm(missions: const []);

      // Assert
      expect(alarmWithMissions.missions.isNotEmpty, isTrue);
      expect(alarmWithoutMissions.missions.isEmpty, isTrue);
    });

    test('snooze configuration works correctly', () {
      // Arrange & Act
      final alarm = _createTestAlarm(
        snoozeEnabled: true,
        snoozeInterval: 10,
        maxSnoozeCount: 5,
      );

      // Assert
      expect(alarm.snooze.enabled, isTrue);
      expect(alarm.snooze.intervalMinutes, equals(10));
      expect(alarm.snooze.maxCount, equals(5));
    });

    test('can disable snooze', () {
      // Arrange & Act
      final alarm = _createTestAlarm(snoozeEnabled: false);

      // Assert
      expect(alarm.snooze.enabled, isFalse);
    });

    test('snooze count can be tracked', () {
      // Arrange & Act
      final alarm = _createTestAlarm(
        currentSnoozeCount: 2,
        maxSnoozeCount: 3,
      );

      // Assert
      expect(alarm.currentSnoozeCount, equals(2));
      expect(alarm.snooze.maxCount, equals(3));
      expect(alarm.currentSnoozeCount < alarm.snooze.maxCount, isTrue);
    });

    test('alarm can reach max snooze count', () {
      // Arrange & Act
      final alarm = _createTestAlarm(
        currentSnoozeCount: 3,
        maxSnoozeCount: 3,
      );

      // Assert
      expect(alarm.currentSnoozeCount, equals(alarm.snooze.maxCount));
      expect(alarm.currentSnoozeCount >= alarm.snooze.maxCount, isTrue);
    });

    test('copyWith creates new alarm with updated fields', () {
      // Arrange
      final original = _createTestAlarm(
        label: 'Original',
        enabled: true,
        currentSnoozeCount: 0,
      );

      // Act
      final updated = original.copyWith(
        label: 'Updated',
        enabled: false,
        currentSnoozeCount: 1,
      );

      // Assert
      expect(updated.id, equals(original.id));
      expect(updated.label, equals('Updated'));
      expect(updated.enabled, isFalse);
      expect(updated.currentSnoozeCount, equals(1));
      expect(original.label, equals('Original')); // Original unchanged
    });

    test('alarm has correct default values', () {
      // Arrange & Act
      final alarm = _createTestAlarm();

      // Assert
      expect(alarm.enabled, isTrue);
      expect(alarm.currentSnoozeCount, equals(0));
      expect(alarm.schemaVersion, equals(1));
    });

    test('weekly recurrence supports all days', () {
      // Arrange & Act
      final everyday = _createTestAlarm(
        days: const {0, 1, 2, 3, 4, 5, 6},
      );

      // Assert
      expect((everyday.recurrence as WeeklyRecurrence).days.length, equals(7));
    });

    test('weekly recurrence supports single day', () {
      // Arrange & Act
      final monday = _createTestAlarm(days: const {1});

      // Assert
      expect((monday.recurrence as WeeklyRecurrence).days, equals({1}));
    });

    test('weekly recurrence supports weekdays only', () {
      // Arrange & Act
      final weekdays = _createTestAlarm(
        days: const {1, 2, 3, 4, 5},
      );

      // Assert
      expect((weekdays.recurrence as WeeklyRecurrence).days.length, equals(5));
      expect(
        (weekdays.recurrence as WeeklyRecurrence).days.contains(0),
        isFalse,
      );
      expect(
        (weekdays.recurrence as WeeklyRecurrence).days.contains(6),
        isFalse,
      );
    });

    test('alarm sound can be system ringtone', () {
      // Arrange & Act
      final alarm = _createTestAlarm();

      // Assert
      expect(alarm.sound, isA<SystemRingtone>());
      expect((alarm.sound as SystemRingtone).ringtoneId, equals('default'));
    });

    test('vibration can be enabled or disabled', () {
      // Arrange & Act
      final withVibration = Alarm(
        id: 'test-1',
        timeLocal: const TimeLocal(hour: 7, minute: 0),
        timezone: 'America/New_York',
        label: 'Test',
        recurrence: const RecurrenceRule.weekly(days: {1}),
        enabled: true,
        missions: const [],
        sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
        vibration: const VibrationConfig(enabled: true),
        snooze: const SnoozeConfig(enabled: false),
        volumeRamp: const VolumeRamp(enabled: false),
        currentSnoozeCount: 0,
      );

      final withoutVibration = withVibration.copyWith(
        vibration: const VibrationConfig(enabled: false),
      );

      // Assert
      expect(withVibration.vibration.enabled, isTrue);
      expect(withoutVibration.vibration.enabled, isFalse);
    });

    test('volume ramp can be configured', () {
      // Arrange & Act
      final alarm = Alarm(
        id: 'test-2',
        timeLocal: const TimeLocal(hour: 6, minute: 0),
        timezone: 'America/New_York',
        label: 'Gentle Wake',
        recurrence: const RecurrenceRule.weekly(days: {1, 2, 3, 4, 5}),
        enabled: true,
        missions: const [],
        sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
        vibration: const VibrationConfig(enabled: true),
        snooze: const SnoozeConfig(enabled: true),
        volumeRamp: const VolumeRamp(enabled: true),
        currentSnoozeCount: 0,
      );

      // Assert
      expect(alarm.volumeRamp.enabled, isTrue);
    });
  });

  group('TimeLocal Model Tests', () {
    test('creates valid time', () {
      // Arrange & Act
      const time = TimeLocal(hour: 14, minute: 30);

      // Assert
      expect(time.hour, equals(14));
      expect(time.minute, equals(30));
    });

    test('hour24 getter returns correct value', () {
      // Arrange & Act
      const morning = TimeLocal(hour: 7, minute: 0);
      const afternoon = TimeLocal(hour: 14, minute: 30);
      const midnight = TimeLocal(hour: 0, minute: 0);

      // Assert
      expect(morning.hour24, equals(7));
      expect(afternoon.hour24, equals(14));
      expect(midnight.hour24, equals(0));
    });

    test('hour24 returns correct 24-hour format', () {
      // Arrange
      const morning = TimeLocal(hour: 7, minute: 30);
      const evening = TimeLocal(hour: 19, minute: 45);

      // Assert
      expect(morning.hour24, equals(7));
      expect(evening.hour24, equals(19));
    });
  });

  group('MissionRequirement Tests', () {
    test('creates selfie mission requirement', () {
      // Arrange & Act
      const mission = MissionRequirement.selfie();

      // Assert
      expect(mission, isA<MissionRequirement>());
    });

    test('creates shake mission with target count', () {
      // Arrange & Act
      const mission = MissionRequirement.shake(targetCount: 100);

      // Assert
      expect(mission, isA<MissionRequirement>());
    });

    test('creates shape mission with configuration', () {
      // Arrange & Act
      const mission = MissionRequirement.shape(
        eligibleShapes: [ShapeType.circle, ShapeType.square],
        passingScore: 0.8,
      );

      // Assert
      expect(mission, isA<MissionRequirement>());
    });

    test('shake mission can be created with different target counts', () {
      // Arrange & Act
      const mission1 = MissionRequirement.shake(targetCount: 50);
      const mission2 = MissionRequirement.shake(targetCount: 100);

      // Assert
      expect(mission1, isA<MissionRequirement>());
      expect(mission2, isA<MissionRequirement>());
    });

    test('shape mission supports all shape types', () {
      // Arrange & Act
      const circleOnly = MissionRequirement.shape(
        eligibleShapes: [ShapeType.circle],
        passingScore: 0.7,
      );
      const allShapes = MissionRequirement.shape(
        eligibleShapes: [
          ShapeType.circle,
          ShapeType.triangle,
          ShapeType.square,
        ],
        passingScore: 0.7,
      );

      // Assert
      expect(circleOnly, isA<MissionRequirement>());
      expect(allShapes, isA<MissionRequirement>());
    });
  });
}
