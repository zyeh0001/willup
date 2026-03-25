import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';

void main() {
  group('AlarmIdExtension', () {
    Alarm createTestAlarm(String id) {
      return Alarm(
        id: id,
        timeLocal: const TimeLocal(hour: 7, minute: 0),
        timezone: 'America/New_York',
        label: 'Test Alarm',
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
        updatedAt: DateTime.now(),
      );
    }

    test('nativeId returns deterministic value for same UUID', () {
      // Arrange
      const uuid = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
      final alarm1 = createTestAlarm(uuid);
      final alarm2 = createTestAlarm(uuid);

      // Act
      final nativeId1 = alarm1.nativeId;
      final nativeId2 = alarm2.nativeId;

      // Assert
      expect(nativeId1, equals(nativeId2));
    });

    test('nativeId returns non-negative 31-bit integer', () {
      // Arrange - various UUIDs to test
      final uuids = [
        'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        'ffffffff-ffff-ffff-ffff-ffffffffffff',
        '00000000-0000-0000-0000-000000000000',
        '12345678-1234-5678-1234-567812345678',
        'deadbeef-cafe-babe-dead-beefcafebabe',
      ];

      for (final uuid in uuids) {
        final alarm = createTestAlarm(uuid);

        // Act
        final nativeId = alarm.nativeId;

        // Assert - must be non-negative and fit in 31 bits
        // Note: 00000000 UUID produces 0, which is valid
        expect(nativeId, greaterThanOrEqualTo(0));
        expect(nativeId, lessThanOrEqualTo(0x7FFFFFFF));
      }
    });

    test('nativeId returns different values for different UUIDs', () {
      // Arrange
      const uuid1 = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
      const uuid2 = 'b2c3d4e5-f6a7-8901-bcde-f12345678901';
      const uuid3 = 'c3d4e5f6-a7b8-9012-cdef-123456789012';

      final alarm1 = createTestAlarm(uuid1);
      final alarm2 = createTestAlarm(uuid2);
      final alarm3 = createTestAlarm(uuid3);

      // Act
      final nativeId1 = alarm1.nativeId;
      final nativeId2 = alarm2.nativeId;
      final nativeId3 = alarm3.nativeId;

      // Assert - all should be different
      expect(nativeId1, isNot(equals(nativeId2)));
      expect(nativeId2, isNot(equals(nativeId3)));
      expect(nativeId1, isNot(equals(nativeId3)));
    });

    test('nativeId handles UUIDs with all zeros', () {
      // Arrange
      const uuid = '00000000-0000-0000-0000-000000000000';
      final alarm = createTestAlarm(uuid);

      // Act
      final nativeId = alarm.nativeId;

      // Assert - should be 0 (which is still valid for our purposes)
      // The first 8 chars are '00000000' which parses to 0
      expect(nativeId, equals(0));
    });

    test('nativeId handles UUIDs with all fs (max value)', () {
      // Arrange
      const uuid = 'ffffffff-ffff-ffff-ffff-ffffffffffff';
      final alarm = createTestAlarm(uuid);

      // Act
      final nativeId = alarm.nativeId;

      // Assert - should be masked to 31 bits
      // 0xffffffff & 0x7FFFFFFF = 0x7FFFFFFF
      expect(nativeId, equals(0x7FFFFFFF));
    });

    test('nativeId is consistent across multiple calls', () {
      // Arrange
      const uuid = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
      final alarm = createTestAlarm(uuid);

      // Act - call multiple times
      final results = List.generate(100, (_) => alarm.nativeId);

      // Assert - all should be identical
      expect(results.toSet().length, equals(1));
    });

    test('nativeId collision probability is low for sample UUIDs', () {
      // Arrange - generate multiple UUIDs and check for collisions
      // Note: We can't test true randomness, but we can verify uniqueness
      // for UUIDs with DIFFERENT first 8 characters (which is what we hash)
      final uuids = [
        '550e8400-e29b-41d4-a716-446655440000',
        '6ba7b810-9dad-11d1-80b4-00c04fd430c8',
        'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        '7c9e6679-7425-40de-944b-e07fc1f90ae7',
        '3f2504e0-4f89-11d3-9a0c-0305e82c3301',
        'a1234567-aaaa-bbbb-cccc-ddddeeeeeeee',
        'b2345678-aaaa-bbbb-cccc-ddddeeeeeeee',
        'c3456789-aaaa-bbbb-cccc-ddddeeeeeeee',
        'd4567890-aaaa-bbbb-cccc-ddddeeeeeeee',
        'e5678901-aaaa-bbbb-cccc-ddddeeeeeeee',
      ];

      final nativeIds = <int>{};
      for (final uuid in uuids) {
        final alarm = createTestAlarm(uuid);
        nativeIds.add(alarm.nativeId);
      }

      // Assert - all nativeIds should be unique for UUIDs with different first 8 chars
      expect(nativeIds.length, equals(uuids.length));
    });

    test('nativeId collides when first 8 chars are identical', () {
      // Arrange - UUIDs with same first 8 characters but different rest
      // These SHOULD collide because we only use first 8 chars
      const uuid1 = '3f2504e0-4f89-11d3-9a0c-0305e82c3301';
      const uuid2 = '3f2504e0-xxxx-yyyy-zzzz-111111111111';

      final alarm1 = createTestAlarm(uuid1);
      final alarm2 = createTestAlarm(uuid2);

      // Act & Assert - same first 8 chars means same nativeId
      expect(alarm1.nativeId, equals(alarm2.nativeId));
    });
  });
}
