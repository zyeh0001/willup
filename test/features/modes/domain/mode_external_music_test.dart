import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';

void main() {
  group('Mode External Music Support', () {
    test(
      'Mode with externalMusicSource serializes and deserializes correctly',
      () {
        // Arrange
        final externalMusic = AlarmSound.appAsset(
          assetPath: 'external_music_path',
          loop: true,
        );

        final mode = Mode.create(
          name: 'Test Mode',
          type: ModeType.custom,
          duration: Duration(minutes: 30),
          whiteNoise: false,
          externalMusicSource: externalMusic,
          doNotDisturb: false,
          strictMode: false,
          schedule: ModeSchedule.disabled(),
        );

        // Act
        final json = mode.toJson();
        final decoded = Mode.fromJson(json);

        // Assert
        expect(decoded.externalMusicSource, isNotNull);
        expect(decoded.externalMusicSource, isA<AlarmSound>());
        decoded.externalMusicSource!.when(
          appAsset: (assetPath, loop) {
            expect(assetPath, 'external_music_path');
            expect(loop, true);
          },
          systemRingtone: (_, _) => fail('Expected appAsset'),
          fileUri: (_, _) => fail('Expected appAsset'),
        );
      },
    );

    test('Mode without externalMusicSource deserializes to null', () {
      // Arrange
      final mode = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: false,
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      // Act
      final json = mode.toJson();
      final decoded = Mode.fromJson(json);

      // Assert
      expect(decoded.externalMusicSource, isNull);
    });

    test('Mode.copyWith updates externalMusicSource correctly', () {
      // Arrange
      final originalMode = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: false,
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      final externalMusic = AlarmSound.appAsset(
        assetPath: 'new_music_path',
        loop: true,
      );

      // Act
      final updatedMode = originalMode.copyWith(
        externalMusicSource: externalMusic,
      );

      // Assert
      expect(updatedMode.externalMusicSource, isNotNull);
      expect(updatedMode.externalMusicSource, equals(externalMusic));
      expect(originalMode.externalMusicSource, isNull);
    });

    test(
      'Mode.copyWith preserves existing externalMusicSource when not specified',
      () {
        // Arrange
        final externalMusic = AlarmSound.appAsset(
          assetPath: 'music_path',
          loop: true,
        );

        final originalMode = Mode.create(
          name: 'Test Mode',
          type: ModeType.custom,
          duration: Duration(minutes: 30),
          whiteNoise: false,
          externalMusicSource: externalMusic,
          doNotDisturb: false,
          strictMode: false,
          schedule: ModeSchedule.disabled(),
        );

        // Act
        final updatedMode = originalMode.copyWith(name: 'Updated Name');

        // Assert
        expect(updatedMode.externalMusicSource, isNotNull);
        expect(updatedMode.externalMusicSource, equals(externalMusic));
        expect(updatedMode.name, 'Updated Name');
      },
    );

    test(
      'Backward compatibility: Old JSON without externalMusicSource field',
      () {
        // Arrange - JSON representing old mode data without externalMusicSource
        final oldJson = {
          'id': 'test-id',
          'name': 'Old Mode',
          'type': 'custom',
          'durationMinutes': 45,
          'whiteNoise': true,
          'whiteNoiseSound': {
            'runtimeType': 'appAsset',
            'assetPath': 'assets/audio/white_noise/campfire.mp3',
            'loop': true,
          },
          'whiteNoiseVolume': 0.8,
          'appBlocker': {
            'enabled': false,
            'blockedTargets': [],
            'permissionState': {
              'usageStatsPermission': false,
              'accessibilityServicePermission': false,
              'notificationPolicyPermission': false,
              'canDrawOverlaysPermission': false,
            },
          },
          'doNotDisturb': false,
          'strictMode': false,
          'schedule': {
            'enabled': false,
            'time': {'hour24': 22, 'minute': 0},
            'daily': false,
            'days': [],
          },
          'isBuiltIn': false,
          'createdAt': '2024-01-01T00:00:00.000Z',
          'updatedAt': '2024-01-01T00:00:00.000Z',
        };

        // Act
        final mode = Mode.fromJson(oldJson);

        // Assert
        expect(mode.externalMusicSource, isNull);
        expect(mode.name, 'Old Mode');
        expect(mode.whiteNoise, true);
      },
    );

    test('Mode can have both whiteNoise and externalMusicSource fields', () {
      // Arrange - Even though UI enforces one or the other, the model should support both
      final whiteNoiseSound = AlarmSound.appAsset(
        assetPath: 'assets/audio/white_noise/rain.mp3',
        loop: true,
      );

      final externalMusic = AlarmSound.appAsset(
        assetPath: 'external_music',
        loop: true,
      );

      final mode = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: true,
        whiteNoiseSound: whiteNoiseSound,
        externalMusicSource: externalMusic,
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      // Act
      final json = mode.toJson();
      final decoded = Mode.fromJson(json);

      // Assert
      expect(decoded.whiteNoise, true);
      expect(decoded.whiteNoiseSound, isNotNull);
      expect(decoded.externalMusicSource, isNotNull);
    });
  });
}
