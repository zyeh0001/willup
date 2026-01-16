import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';

/// Common alarm sound fixtures for mode tests.
class ModeTestSounds {
  ModeTestSounds._();

  static const campfire = AlarmSound.appAsset(
    assetPath: 'assets/audio/white_noise/campfire.mp3',
  );

  static const rain = AlarmSound.appAsset(
    assetPath: 'assets/audio/white_noise/rain.mp3',
    loop: true,
  );

  static const forest = AlarmSound.appAsset(
    assetPath: 'assets/audio/white_noise/forest.mp3',
  );

  static const externalMusic = AlarmSound.appAsset(
    assetPath: 'external_music_path',
    loop: true,
  );
}

/// Factory for creating test Mode instances with sensible defaults.
///
/// Use named parameters to override specific fields as needed.
Mode createTestMode({
  String name = 'Test Mode',
  ModeType type = ModeType.custom,
  Duration duration = const Duration(minutes: 30),
  bool whiteNoise = false,
  AlarmSound? whiteNoiseSound,
  double whiteNoiseVolume = 0.6,
  AlarmSound? externalMusicSource,
  AppBlockerSettings? appBlocker,
  bool doNotDisturb = false,
  bool strictMode = false,
  ModeSchedule? schedule,
  bool isBuiltIn = false,
}) {
  return Mode.create(
    name: name,
    type: type,
    duration: duration,
    whiteNoise: whiteNoise,
    whiteNoiseSound: whiteNoiseSound,
    whiteNoiseVolume: whiteNoiseVolume,
    externalMusicSource: externalMusicSource,
    appBlocker: appBlocker ?? AppBlockerSettings.disabled(),
    doNotDisturb: doNotDisturb,
    strictMode: strictMode,
    schedule: schedule ?? ModeSchedule.disabled(),
    isBuiltIn: isBuiltIn,
  );
}

/// Creates a focus mode with white noise enabled.
Mode createFocusModeWithWhiteNoise({
  AlarmSound sound = ModeTestSounds.campfire,
  Duration duration = const Duration(minutes: 25),
}) {
  return createTestMode(
    name: 'Focus',
    type: ModeType.focus,
    duration: duration,
    whiteNoise: true,
    whiteNoiseSound: sound,
    doNotDisturb: true,
  );
}

/// Creates a sleep mode for testing.
Mode createSleepModeWithExternalMusic({
  AlarmSound? externalMusic,
  Duration duration = const Duration(minutes: 45),
}) {
  return createTestMode(
    name: 'Sleep',
    type: ModeType.preSleep,
    duration: duration,
    externalMusicSource: externalMusic ?? ModeTestSounds.externalMusic,
    doNotDisturb: true,
    isBuiltIn: true,
  );
}
