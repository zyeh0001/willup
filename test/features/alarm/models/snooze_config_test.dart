import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';

/// Unit tests for SnoozeConfig model and logic
void main() {
  group('SnoozeConfig Tests', () {
    test('creates snooze config with default values', () {
      // Arrange & Act
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 3,
      );

      // Assert
      expect(config.enabled, isTrue);
      expect(config.intervalMinutes, equals(5));
      expect(config.maxCount, equals(3));
    });

    test('creates disabled snooze config', () {
      // Arrange & Act
      const config = SnoozeConfig(enabled: false);

      // Assert
      expect(config.enabled, isFalse);
    });

    test('allows different snooze intervals', () {
      // Arrange & Act
      const short = SnoozeConfig(enabled: true, intervalMinutes: 5);
      const medium = SnoozeConfig(enabled: true, intervalMinutes: 10);
      const long = SnoozeConfig(enabled: true, intervalMinutes: 15);

      // Assert
      expect(short.intervalMinutes, equals(5));
      expect(medium.intervalMinutes, equals(10));
      expect(long.intervalMinutes, equals(15));
    });

    test('allows different max snooze counts', () {
      // Arrange & Act
      const few = SnoozeConfig(enabled: true, maxCount: 1);
      const several = SnoozeConfig(enabled: true, maxCount: 3);
      const many = SnoozeConfig(enabled: true, maxCount: 5);

      // Assert
      expect(few.maxCount, equals(1));
      expect(several.maxCount, equals(3));
      expect(many.maxCount, equals(5));
    });

    test('copyWith creates new config with updated values', () {
      // Arrange
      const original = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 3,
      );

      // Act
      final updated = original.copyWith(enabled: false, intervalMinutes: 10);

      // Assert
      expect(updated.enabled, isFalse);
      expect(updated.intervalMinutes, equals(10));
      expect(updated.maxCount, equals(3)); // Unchanged
      expect(original.enabled, isTrue); // Original unchanged
    });

    test('can check if snoozes are available', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 3,
      );

      // Simulate snooze counts
      const currentCount1 = 0;
      const currentCount2 = 2;
      const currentCount3 = 3;

      // Act & Assert
      expect(currentCount1 < config.maxCount, isTrue);
      expect(currentCount2 < config.maxCount, isTrue);
      expect(currentCount3 < config.maxCount, isFalse);
    });

    test('calculates remaining snoozes correctly', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 5,
      );

      // Act
      final remaining0 = config.maxCount - 0;
      final remaining2 = config.maxCount - 2;
      final remaining5 = config.maxCount - 5;

      // Assert
      expect(remaining0, equals(5));
      expect(remaining2, equals(3));
      expect(remaining5, equals(0));
    });

    test('snooze interval determines next alarm time', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 10,
        maxCount: 3,
      );

      final now = DateTime(2024, 1, 1, 7, 0); // 7:00 AM

      // Act
      final snoozeTime = now.add(Duration(minutes: config.intervalMinutes));

      // Assert
      expect(snoozeTime.hour, equals(7));
      expect(snoozeTime.minute, equals(10));
    });

    test('multiple snoozes stack correctly', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 3,
      );

      final original = DateTime(2024, 1, 1, 7, 0); // 7:00 AM

      // Act
      final firstSnooze = original.add(
        Duration(minutes: config.intervalMinutes),
      );
      final secondSnooze = firstSnooze.add(
        Duration(minutes: config.intervalMinutes),
      );
      final thirdSnooze = secondSnooze.add(
        Duration(minutes: config.intervalMinutes),
      );

      // Assert
      expect(firstSnooze.minute, equals(5)); // 7:05
      expect(secondSnooze.minute, equals(10)); // 7:10
      expect(thirdSnooze.minute, equals(15)); // 7:15
    });

    test('disabled snooze should not be used', () {
      // Arrange
      const disabledConfig = SnoozeConfig(enabled: false);
      const enabledConfig = SnoozeConfig(enabled: true);

      // Assert
      expect(disabledConfig.enabled, isFalse);
      expect(enabledConfig.enabled, isTrue);
    });
  });

  group('SnoozeConfig Edge Cases', () {
    test('zero max count means no snoozes allowed', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 0,
      );

      // Assert
      expect(config.maxCount, equals(0));
      expect(0 < config.maxCount, isFalse);
    });

    test('large snooze interval is supported', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 60, // 1 hour
        maxCount: 1,
      );

      // Assert
      expect(config.intervalMinutes, equals(60));
    });

    test('high max count is supported', () {
      // Arrange
      const config = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 10,
      );

      // Assert
      expect(config.maxCount, equals(10));
    });

    test('equality works correctly', () {
      // Arrange
      const config1 = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 3,
      );
      const config2 = SnoozeConfig(
        enabled: true,
        intervalMinutes: 5,
        maxCount: 3,
      );
      const config3 = SnoozeConfig(
        enabled: false,
        intervalMinutes: 5,
        maxCount: 3,
      );

      // Assert
      expect(config1, equals(config2));
      expect(config1, isNot(equals(config3)));
    });
  });
}
