import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer.dart';

void main() {
  group('SleepTimer', () {
    group('isActive', () {
      test('returns false when startedAt is null', () {
        final timer = SleepTimer.idle();
        expect(timer.isActive, false);
      });

      test('returns true when startedAt is not null', () {
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: DateTime.now());
        expect(timer.isActive, true);
      });
    });

    group('remaining', () {
      test('returns full duration when timer is not active', () {
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        );
        expect(timer.remaining, const Duration(minutes: 30));
      });

      test('calculates remaining time correctly when active', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 10)));

        // Should have ~20 minutes remaining
        final remaining = timer.remaining;
        expect(remaining.inMinutes, closeTo(20, 1));
      });

      test('returns Duration.zero when timer has completed', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 31)));

        expect(timer.remaining, Duration.zero);
      });
    });

    group('elapsed', () {
      test('returns Duration.zero when timer is not active', () {
        final timer = SleepTimer.idle();
        expect(timer.elapsed, Duration.zero);
      });

      test('calculates elapsed time correctly when active', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 10)));

        // Should have ~10 minutes elapsed
        final elapsed = timer.elapsed;
        expect(elapsed.inMinutes, closeTo(10, 1));
      });

      test('caps elapsed at duration when timer has completed', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 35)));

        // Elapsed should be capped at 30 minutes (the duration)
        expect(timer.elapsed, const Duration(minutes: 30));
      });
    });

    group('progress', () {
      test('returns 0.0 when timer is not active', () {
        final timer = SleepTimer.idle();
        expect(timer.progress, 0.0);
      });

      test('calculates progress correctly when active', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 15)));

        // Should be at 50% progress
        expect(timer.progress, closeTo(0.5, 0.05));
      });

      test('returns 1.0 when timer has completed', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 31)));

        expect(timer.progress, 1.0);
      });

      test('handles zero duration gracefully', () {
        final timer = SleepTimer.create(
          duration: Duration.zero,
        ).copyWith(startedAt: DateTime.now());

        expect(timer.progress, 1.0);
      });
    });

    group('isComplete', () {
      test('returns false when timer is not active', () {
        final timer = SleepTimer.idle();
        expect(timer.isComplete, false);
      });

      test('returns false when timer is active but not complete', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 10)));

        expect(timer.isComplete, false);
      });

      test('returns true when timer is active and has completed', () {
        final now = DateTime.now();
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: now.subtract(const Duration(minutes: 31)));

        expect(timer.isComplete, true);
      });
    });

    group('factory constructors', () {
      test('create() generates unique ID', () {
        final timer1 = SleepTimer.create(
          duration: const Duration(minutes: 30),
        );
        final timer2 = SleepTimer.create(
          duration: const Duration(minutes: 30),
        );

        expect(timer1.id, isNot(timer2.id));
      });

      test('create() accepts all parameters', () {
        const sound = AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 45),
          playWhiteNoise: true,
          whiteNoiseSound: sound,
          whiteNoiseVolume: 0.6,
        );

        expect(timer.duration, const Duration(minutes: 45));
        expect(timer.playWhiteNoise, true);
        expect(timer.whiteNoiseSound, sound);
        expect(timer.whiteNoiseVolume, 0.6);
        expect(timer.startedAt, null);
      });

      test('idle() creates timer with default values', () {
        final timer = SleepTimer.idle();

        expect(timer.duration, const Duration(hours: 1));
        expect(timer.playWhiteNoise, false);
        expect(timer.whiteNoiseSound, null);
        expect(timer.whiteNoiseVolume, 0.8);
        expect(timer.startedAt, null);
      });
    });

    group('copyWith', () {
      test('creates copy with updated values', () {
        final original = SleepTimer.idle();
        final now = DateTime.now();
        const sound = AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );

        final updated = original.copyWith(
          duration: const Duration(minutes: 60),
          startedAt: now,
          playWhiteNoise: true,
          whiteNoiseSound: sound,
          whiteNoiseVolume: 0.5,
        );

        expect(updated.id, original.id);
        expect(updated.duration, const Duration(minutes: 60));
        expect(updated.startedAt, now);
        expect(updated.playWhiteNoise, true);
        expect(updated.whiteNoiseSound, sound);
        expect(updated.whiteNoiseVolume, 0.5);
      });

      test('preserves original values when not specified', () {
        final original = SleepTimer.create(
          duration: const Duration(minutes: 45),
          playWhiteNoise: true,
          whiteNoiseVolume: 0.7,
        );

        final updated = original.copyWith(duration: const Duration(minutes: 60));

        expect(updated.id, original.id);
        expect(updated.duration, const Duration(minutes: 60));
        expect(updated.playWhiteNoise, original.playWhiteNoise);
        expect(updated.whiteNoiseVolume, original.whiteNoiseVolume);
      });
    });

    group('JSON serialization', () {
      test('toJson() serializes correctly', () {
        final now = DateTime.now();
        const sound = AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 45),
          playWhiteNoise: true,
          whiteNoiseSound: sound,
          whiteNoiseVolume: 0.6,
        ).copyWith(startedAt: now);

        final json = timer.toJson();

        expect(json['id'], timer.id);
        expect(json['durationMinutes'], 45);
        expect(json['startedAt'], now.toIso8601String());
        expect(json['playWhiteNoise'], true);
        expect(json['whiteNoiseSound'], isNotNull);
        expect(json['whiteNoiseVolume'], 0.6);
      });

      test('toJson() handles null values correctly', () {
        final timer = SleepTimer.idle();
        final json = timer.toJson();

        expect(json['startedAt'], null);
        expect(json['whiteNoiseSound'], null);
      });

      test('fromJson() deserializes correctly', () {
        final now = DateTime.now();
        const sound = AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );
        final json = {
          'id': 'test-id',
          'durationMinutes': 45,
          'startedAt': now.toIso8601String(),
          'playWhiteNoise': true,
          'whiteNoiseSound': sound.toJson(),
          'whiteNoiseVolume': 0.6,
        };

        final timer = SleepTimer.fromJson(json);

        expect(timer.id, 'test-id');
        expect(timer.duration, const Duration(minutes: 45));
        expect(timer.startedAt?.toIso8601String(), now.toIso8601String());
        expect(timer.playWhiteNoise, true);
        expect(timer.whiteNoiseSound, isNotNull);
        expect(timer.whiteNoiseVolume, 0.6);
      });

      test('fromJson() handles null values correctly', () {
        final json = {
          'id': 'test-id',
          'durationMinutes': 30,
          'playWhiteNoise': false,
        };

        final timer = SleepTimer.fromJson(json);

        expect(timer.id, 'test-id');
        expect(timer.duration, const Duration(minutes: 30));
        expect(timer.startedAt, null);
        expect(timer.whiteNoiseSound, null);
        expect(timer.whiteNoiseVolume, 0.8); // default value
      });

      test('fromJson() generates ID if missing', () {
        final json = {
          'durationMinutes': 30,
          'playWhiteNoise': false,
        };

        final timer = SleepTimer.fromJson(json);

        expect(timer.id, isNotEmpty);
      });

      test('fromJson() uses defaults for missing values', () {
        final json = <String, dynamic>{};

        final timer = SleepTimer.fromJson(json);

        expect(timer.id, isNotEmpty);
        expect(timer.duration, const Duration(hours: 1));
        expect(timer.playWhiteNoise, false);
        expect(timer.whiteNoiseVolume, 0.8);
      });

      test('round trip serialization preserves data', () {
        final now = DateTime.now();
        const sound = AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );
        final original = SleepTimer.create(
          duration: const Duration(minutes: 45),
          playWhiteNoise: true,
          whiteNoiseSound: sound,
          whiteNoiseVolume: 0.6,
        ).copyWith(startedAt: now);

        final json = original.toJson();
        final deserialized = SleepTimer.fromJson(json);

        expect(deserialized.id, original.id);
        expect(deserialized.duration, original.duration);
        expect(
          deserialized.startedAt?.toIso8601String(),
          original.startedAt?.toIso8601String(),
        );
        expect(deserialized.playWhiteNoise, original.playWhiteNoise);
        expect(deserialized.whiteNoiseVolume, original.whiteNoiseVolume);
      });
    });

    group('equality', () {
      test('identical timers are equal', () {
        final timer = SleepTimer.idle();
        expect(timer == timer, true);
      });

      test('timers with same values are equal', () {
        const id = 'test-id';
        final now = DateTime.now();
        const sound = AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );

        final timer1 = SleepTimer(
          id: id,
          duration: const Duration(minutes: 30),
          startedAt: now,
          playWhiteNoise: true,
          whiteNoiseSound: sound,
          whiteNoiseVolume: 0.8,
        );

        final timer2 = SleepTimer(
          id: id,
          duration: const Duration(minutes: 30),
          startedAt: now,
          playWhiteNoise: true,
          whiteNoiseSound: sound,
          whiteNoiseVolume: 0.8,
        );

        expect(timer1 == timer2, true);
        expect(timer1.hashCode, timer2.hashCode);
      });

      test('timers with different values are not equal', () {
        final timer1 = SleepTimer.create(
          duration: const Duration(minutes: 30),
        );
        final timer2 = SleepTimer.create(
          duration: const Duration(minutes: 45),
        );

        expect(timer1 == timer2, false);
      });
    });

    group('toString', () {
      test('includes key information', () {
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 45),
        );
        final str = timer.toString();

        expect(str, contains('SleepTimer'));
        expect(str, contains('id:'));
        expect(str, contains('duration: 45min'));
        expect(str, contains('isActive: false'));
        expect(str, contains('remaining: 45min'));
      });

      test('reflects active state', () {
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: DateTime.now());

        final str = timer.toString();

        expect(str, contains('isActive: true'));
      });
    });
  });
}
