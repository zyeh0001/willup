import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';

/// Simple white noise playback service for sleep timer
///
/// This is a lightweight wrapper around just_audio specifically for sleep timer.
/// Unlike WhiteNoisePlaybackController (which is tied to Mode sessions),
/// this service provides simple play/stop/volume control for sleep timer use.
class WhiteNoiseService {
  AudioPlayer? _player;
  bool _isPlaying = false;

  /// Whether white noise is currently playing
  bool get isPlaying => _isPlaying;

  /// Starts playing white noise
  ///
  /// Configures audio session, loads sound, and starts looping playback
  Future<void> play({required AlarmSound sound, double volume = 0.8}) async {
    try {
      // Initialize player if needed
      _player ??= AudioPlayer();

      // Configure audio session for background playback
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            usage: AndroidAudioUsage.media,
          ),
          androidWillPauseWhenDucked: true,
        ),
      );

      // Load and play the sound
      await _loadSound(sound);
      await _player!.setVolume(volume);
      await _player!.setLoopMode(LoopMode.one); // Loop continuously
      await _player!.play();

      _isPlaying = true;
      debugPrint('White noise started: ${sound.toString()}');
    } catch (e) {
      debugPrint('Failed to play white noise: $e');
      _isPlaying = false;
      rethrow;
    }
  }

  /// Stops white noise playback
  Future<void> stop() async {
    try {
      await _player?.stop();
      _isPlaying = false;
      debugPrint('White noise stopped');
    } catch (e) {
      debugPrint('Error stopping white noise: $e');
    }
  }

  /// Updates playback volume
  Future<void> setVolume(double volume) async {
    await _player?.setVolume(volume);
  }

  /// Disposes of resources
  Future<void> dispose() async {
    try {
      await _player?.dispose();
      _player = null;
      _isPlaying = false;
      debugPrint('White noise service disposed');
    } catch (e) {
      debugPrint('Error disposing white noise service: $e');
    }
  }

  /// Loads a sound into the audio player
  Future<void> _loadSound(AlarmSound sound) async {
    await sound.when(
      systemRingtone: (ringtoneId, loop) async {
        // System ringtones not supported for white noise
        throw UnsupportedError(
          'System ringtones are not supported for sleep timer white noise',
        );
      },
      appAsset: (assetPath, loop) async {
        await _player!.setAsset(assetPath);
      },
      fileUri: (uri, loop) async {
        await _player!.setFilePath(uri);
      },
    );
  }
}
