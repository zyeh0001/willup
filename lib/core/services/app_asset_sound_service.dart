/// Service for managing app asset sounds (alarm sounds and white noise)
///
/// Provides lists of built-in sounds bundled with the app
class AppAssetSoundService {
  /// Get list of all app asset alarm sounds
  ///
  /// Note: Flutter doesn't support runtime asset enumeration,
  /// so this list must be manually maintained to match assets/audio/alarm/
  static List<AppAssetSound> getAlarmSounds() {
    return [
      const AppAssetSound(
        assetPath: 'assets/audio/alarm/campfire.mp3',
        title: 'Campfire',
      ),
    ];
  }

  /// Get list of all app asset white noise sounds
  ///
  /// Note: Flutter doesn't support runtime asset enumeration,
  /// so this list must be manually maintained to match assets/audio/white_noise/
  static List<AppAssetSound> getWhiteNoiseSounds() {
    return [
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/campfire.mp3',
        title: 'Campfire',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/forest.mp3',
        title: 'Forest',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/keyboard-tapping.mp3',
        title: 'Keyboard Tapping',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/meditation.mp3',
        title: 'Meditation',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/frying-bacon.mp3',
        title: 'Frying Bacon',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/river-stream.mp3',
        title: 'River Stream',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/sea-wave.mp3',
        title: 'Sea Wave',
      ),
      const AppAssetSound(
        assetPath: 'assets/audio/white_noise/zen-wind.mp3',
        title: 'Zen Wind',
      ),
    ];
  }
}

/// Represents a bundled app asset sound (alarm or white noise)
class AppAssetSound {
  const AppAssetSound({required this.assetPath, required this.title});

  final String assetPath;
  final String title;
}
