import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/services/next_trigger_calculator.dart';

void main() {
  setUpAll(() {
    // Initialize timezone data for tests
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/New_York'));
  });

  group('NextTriggerCalculator', () {
    Alarm createTestAlarm({
      required int hour,
      required int minute,
      required Set<int> days,
      bool enabled = true,
      String timezone = 'America/New_York',
    }) {
      return Alarm(
        id: 'test-alarm-${DateTime.now().millisecondsSinceEpoch}',
        timeLocal: TimeLocal(hour: hour, minute: minute),
        timezone: timezone,
        label: 'Test Alarm',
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
        updatedAt: DateTime.now(),
      );
    }

    group('weekday conversion', () {
      test('Sunday (Dart weekday 7) maps to app weekday 0', () {
        // Arrange - alarm set for Sundays only
        // App format: 0=Sun, 1=Mon, ..., 6=Sat
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {0}, // Sunday in app format
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNotNull);
        // The result should be on a Sunday (Dart weekday 7)
        expect(nextTrigger!.weekday, equals(7));
      });

      test('Monday (Dart weekday 1) maps to app weekday 1', () {
        // Arrange - alarm set for Mondays only
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {1}, // Monday in app format
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNotNull);
        // The result should be on a Monday (Dart weekday 1)
        expect(nextTrigger!.weekday, equals(1));
      });

      test('Saturday (Dart weekday 6) maps to app weekday 6', () {
        // Arrange - alarm set for Saturdays only
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {6}, // Saturday in app format
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNotNull);
        // The result should be on a Saturday (Dart weekday 6)
        expect(nextTrigger!.weekday, equals(6));
      });

      test('all weekdays mapping is correct', () {
        // Test each day individually
        // App format: 0=Sun, 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat
        // Dart format: 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat, 7=Sun
        final expectedMapping = {
          0: 7, // App Sunday -> Dart Sunday
          1: 1, // App Monday -> Dart Monday
          2: 2, // App Tuesday -> Dart Tuesday
          3: 3, // App Wednesday -> Dart Wednesday
          4: 4, // App Thursday -> Dart Thursday
          5: 5, // App Friday -> Dart Friday
          6: 6, // App Saturday -> Dart Saturday
        };

        for (final entry in expectedMapping.entries) {
          final appDay = entry.key;
          final dartDay = entry.value;

          final alarm = createTestAlarm(
            hour: 7,
            minute: 0,
            days: {appDay},
          );

          final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

          expect(
            nextTrigger,
            isNotNull,
            reason: 'Should find trigger for app day $appDay',
          );
          expect(
            nextTrigger!.weekday,
            equals(dartDay),
            reason: 'App day $appDay should map to Dart weekday $dartDay',
          );
        }
      });

      test('multiple weekdays are handled correctly', () {
        // Arrange - weekdays Monday through Friday (app format: 1-5)
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {1, 2, 3, 4, 5}, // Mon-Fri in app format
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNotNull);
        // Result should be Monday through Friday (Dart weekday 1-5)
        expect(nextTrigger!.weekday, inInclusiveRange(1, 5));
      });

      test('weekend days are handled correctly', () {
        // Arrange - weekends only (app format: 0=Sun, 6=Sat)
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {0, 6}, // Sat, Sun in app format
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNotNull);
        // Result should be Saturday (6) or Sunday (7) in Dart format
        expect(
          nextTrigger!.weekday == 6 || nextTrigger.weekday == 7,
          isTrue,
          reason: 'Should be on a weekend day',
        );
      });
    });

    group('disabled alarms', () {
      test('returns null for disabled alarm', () {
        // Arrange
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {1, 2, 3, 4, 5},
          enabled: false,
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNull);
      });
    });

    group('empty days', () {
      test('returns null for weekly alarm with no days', () {
        // Arrange
        final alarm = createTestAlarm(
          hour: 7,
          minute: 0,
          days: {}, // Empty set
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNull);
      });
    });

    group('one-time alarms', () {
      test('returns trigger time for future one-time alarm', () {
        // Arrange
        final futureDate = DateTime.now().add(const Duration(days: 1));
        final alarm = Alarm(
          id: 'test-one-time',
          timeLocal: const TimeLocal(hour: 7, minute: 0),
          timezone: 'America/New_York',
          label: 'One-time Alarm',
          recurrence: RecurrenceRule.oneTime(dateLocal: futureDate),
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
          updatedAt: DateTime.now(),
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNotNull);
        expect(nextTrigger!.year, equals(futureDate.year));
        expect(nextTrigger.month, equals(futureDate.month));
        expect(nextTrigger.day, equals(futureDate.day));
        expect(nextTrigger.hour, equals(7));
        expect(nextTrigger.minute, equals(0));
      });

      test('returns null for past one-time alarm', () {
        // Arrange
        final pastDate = DateTime.now().subtract(const Duration(days: 1));
        final alarm = Alarm(
          id: 'test-one-time-past',
          timeLocal: const TimeLocal(hour: 7, minute: 0),
          timezone: 'America/New_York',
          label: 'Past Alarm',
          recurrence: RecurrenceRule.oneTime(dateLocal: pastDate),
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
          updatedAt: DateTime.now(),
        );

        // Act
        final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

        // Assert
        expect(nextTrigger, isNull);
      });
    });
  });
}
