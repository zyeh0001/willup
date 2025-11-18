import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer.dart';
import 'package:willup/features/sleep_timer/services/sleep_timer_persistence_service.dart';

void main() {
  group('SleepTimerPersistenceService', () {
    late SleepTimerPersistenceService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = SleepTimerPersistenceService.instance;
      await service.init();
    });

    group('save and load', () {
      test('saves and loads active timer correctly', () async {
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

        await service.save(timer);
        final loaded = await service.load();

        expect(loaded, isNotNull);
        expect(loaded!.id, timer.id);
        expect(loaded.duration, timer.duration);
        expect(
          loaded.startedAt?.toIso8601String(),
          timer.startedAt?.toIso8601String(),
        );
        expect(loaded.playWhiteNoise, timer.playWhiteNoise);
        expect(loaded.whiteNoiseSound, isNotNull);
        expect(loaded.whiteNoiseVolume, timer.whiteNoiseVolume);
      });

      test('returns null when no timer is persisted', () async {
        final loaded = await service.load();
        expect(loaded, isNull);
      });

      test('handles corrupted data gracefully', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('active_sleep_timer', 'invalid json');

        final loaded = await service.load();
        expect(loaded, isNull);

        // Verify corrupted data was cleared
        final cleared = prefs.getString('active_sleep_timer');
        expect(cleared, isNull);
      });
    });

    group('clear', () {
      test('removes persisted timer', () async {
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: DateTime.now());

        await service.save(timer);
        final loaded = await service.load();
        expect(loaded, isNotNull);

        await service.clear();
        final clearedLoaded = await service.load();
        expect(clearedLoaded, isNull);
      });

      test('succeeds when no timer is persisted', () async {
        // Should not throw when clearing non-existent data
        await expectLater(service.clear(), completes);
      });
    });

    group('persistence across instances', () {
      test('persists data across service instances', () async {
        final timer = SleepTimer.create(
          duration: const Duration(minutes: 30),
        ).copyWith(startedAt: DateTime.now());

        await service.save(timer);

        // Create new instance
        final newService = SleepTimerPersistenceService.instance;
        await newService.init();
        final loaded = await newService.load();

        expect(loaded, isNotNull);
        expect(loaded!.id, timer.id);
      });
    });
  });
}
