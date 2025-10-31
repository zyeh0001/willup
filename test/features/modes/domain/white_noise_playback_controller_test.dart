import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';

class _FakeAudioHandle implements WhiteNoiseAudioHandle {
  AlarmSound? loadedSound;
  double? loadedVolume;
  bool isPlaying = false;
  bool configured = false;
  int stopCount = 0;

  @override
  Future<void> configureSession() async {
    configured = true;
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<void> load(AlarmSound sound, double volume) async {
    loadedSound = sound;
    loadedVolume = volume;
  }

  @override
  Future<void> pause() async {
    isPlaying = false;
  }

  @override
  Future<void> play() async {
    isPlaying = true;
  }

  @override
  Future<void> stop() async {
    isPlaying = false;
    stopCount += 1;
  }
}

Mode _mode({bool whiteNoise = true, AlarmSound? sound, double volume = 0.6}) {
  return createPreSleepMode().copyWith(
    whiteNoise: whiteNoise,
    whiteNoiseSound:
        sound ??
        const AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/campfire.mp3',
        ),
    whiteNoiseVolume: volume,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WhiteNoisePlaybackController', () {
    late _FakeAudioHandle fakeAudio;
    late ProviderContainer container;
    late WhiteNoisePlaybackController controller;

    setUp(() {
      fakeAudio = _FakeAudioHandle();
      container = ProviderContainer(
        overrides: [whiteNoiseAudioHandleProvider.overrideWithValue(fakeAudio)],
      );
      addTearDown(container.dispose);
      controller = container.read(
        whiteNoisePlaybackControllerProvider.notifier,
      );
    });

    test('auto-starts playback for modes with white noise enabled', () async {
      await controller.prepareFromMode(_mode());

      final state = container.read(whiteNoisePlaybackControllerProvider);
      expect(state.status, WhiteNoiseStatus.playing);
      expect(fakeAudio.isPlaying, isTrue);
      expect(fakeAudio.loadedSound, isNotNull);
      expect(fakeAudio.loadedVolume, closeTo(0.6, 0.0001));
    });

    test('togglePlayback pauses and resumes audio', () async {
      await controller.prepareFromMode(_mode());

      await controller.togglePlayback(); // pause
      var state = container.read(whiteNoisePlaybackControllerProvider);
      expect(state.status, WhiteNoiseStatus.paused);
      expect(state.wasManuallyPaused, isTrue);
      expect(fakeAudio.isPlaying, isFalse);

      await controller.togglePlayback(); // resume
      state = container.read(whiteNoisePlaybackControllerProvider);
      expect(state.status, WhiteNoiseStatus.playing);
      expect(state.wasManuallyPaused, isFalse);
      expect(fakeAudio.isPlaying, isTrue);
    });

    test('session override applies for current session only', () async {
      final original = const AlarmSound.appAsset(
        assetPath: 'assets/audio/white_noise/campfire.mp3',
      );
      final alternate = const AlarmSound.appAsset(
        assetPath: 'assets/audio/white_noise/forest.mp3',
      );

      await controller.prepareFromMode(_mode(sound: original));
      await controller.selectSound(alternate, sessionOnly: true);

      var state = container.read(whiteNoisePlaybackControllerProvider);
      expect(state.sessionOverride, isTrue);
      expect(state.sound, alternate);

      await controller.stopAndReset();
      state = container.read(whiteNoisePlaybackControllerProvider);
      expect(state.status, WhiteNoiseStatus.disabled);
      expect(state.sessionOverride, isFalse);
      expect(state.sound, isNull);
      expect(fakeAudio.stopCount, 1);
    });

    test(
      'manual pause remains paused when lifecycle changes and does not auto-resume',
      () async {
        await controller.prepareFromMode(_mode());
        await controller.togglePlayback(); // pause
        expect(fakeAudio.isPlaying, isFalse);

        controller.handleLifecycleChange(AppLifecycleState.paused);
        controller.handleLifecycleChange(AppLifecycleState.resumed);

        final state = container.read(whiteNoisePlaybackControllerProvider);
        expect(state.status, WhiteNoiseStatus.paused);
        expect(fakeAudio.isPlaying, isFalse);
      },
    );

    test(
      'enabling white noise mid-session prepares audio without auto-play',
      () async {
        final disabledMode = _mode(whiteNoise: false);
        final enabledMode = _mode(whiteNoise: true);

        await controller.handleModeUpdate(disabledMode);

        await controller.handleModeUpdate(enabledMode);

        final state = container.read(whiteNoisePlaybackControllerProvider);
        expect(state.canControl, isTrue);
        expect(state.status, WhiteNoiseStatus.paused);
        expect(state.wasManuallyPaused, isTrue);
        expect(fakeAudio.isPlaying, isFalse);
        expect(fakeAudio.loadedSound, enabledMode.whiteNoiseSound);
      },
    );
  });
}
