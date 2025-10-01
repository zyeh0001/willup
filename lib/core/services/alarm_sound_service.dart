import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

class AlarmSoundService {
  static final AlarmSoundService _instance = AlarmSoundService._internal();
  factory AlarmSoundService() => _instance;
  AlarmSoundService._internal();

  AudioPlayer? _audioPlayer;
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> playAlarm({bool fadeIn = true, int fadeDurationSeconds = 30}) async {
    if (_isPlaying) return;

    try {
      // Configure audio session for alarm playback
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy:
            AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          flags: AndroidAudioFlags.none,
          usage: AndroidAudioUsage.alarm,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: false,
      ));

      // Dispose old player if exists
      await _audioPlayer?.dispose();

      // Create new audio player and start playback
      _audioPlayer = AudioPlayer();
      await _audioPlayer!.setAsset('assets/audio/alarm.mp3');
      await _audioPlayer!.setLoopMode(LoopMode.one);

      // Start with low volume and fade in if enabled
      if (fadeIn) {
        await _audioPlayer!.setVolume(0.1);
        await _audioPlayer!.play();
        _isPlaying = true;

        // Gradually increase volume over fade duration
        _fadeInVolume(fadeDurationSeconds);
      } else {
        await _audioPlayer!.setVolume(1.0);
        await _audioPlayer!.play();
        _isPlaying = true;
      }
    } catch (e) {
      _isPlaying = false;
      // Log error in production app - for now silently fail
    }
  }

  /// Gradually increase volume from 0.1 to 1.0 over the specified duration
  void _fadeInVolume(int durationSeconds) async {
    const steps = 10; // Number of volume increase steps
    final stepDuration = Duration(milliseconds: (durationSeconds * 1000 / steps).round());

    for (int i = 1; i <= steps; i++) {
      if (!_isPlaying || _audioPlayer == null) break;

      await Future.delayed(stepDuration);
      final volume = 0.1 + (0.9 * i / steps); // From 0.1 to 1.0
      await _audioPlayer?.setVolume(volume);
    }
  }

  Future<void> stopAlarm() async {
    try {
      if (_audioPlayer != null) {
        await _audioPlayer!.stop();
        await _audioPlayer!.dispose();
        _audioPlayer = null;
      }
      _isPlaying = false;
    } catch (e) {
      _isPlaying = false;
      _audioPlayer = null;
      // Log error in production app - for now silently fail
    }
  }

  void dispose() {
    _audioPlayer?.dispose();
    _audioPlayer = null;
  }
}
