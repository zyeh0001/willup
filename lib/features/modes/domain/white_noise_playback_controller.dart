import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';

enum WhiteNoiseStatus { disabled, preparing, playing, paused, error }

@immutable
class WhiteNoisePlaybackState {
  const WhiteNoisePlaybackState({
    this.modeId,
    this.status = WhiteNoiseStatus.disabled,
    this.sound,
    this.sessionOverride = false,
    this.wasManuallyPaused = false,
    this.available = false,
    this.errorMessage,
    this.lifecycleState,
  });

  final String? modeId;
  final WhiteNoiseStatus status;
  final AlarmSound? sound;
  final bool sessionOverride;
  final bool wasManuallyPaused;
  final bool available;
  final String? errorMessage;
  final AppLifecycleState? lifecycleState;

  bool get isPlaying => status == WhiteNoiseStatus.playing;
  bool get canControl => available && modeId != null;

  WhiteNoisePlaybackState copyWith({
    String? modeId,
    WhiteNoiseStatus? status,
    AlarmSound? sound,
    bool? sessionOverride,
    bool? wasManuallyPaused,
    bool? available,
    Object? errorMessage = _noError,
    Object? lifecycleState = _noLifecycle,
  }) {
    return WhiteNoisePlaybackState(
      modeId: modeId ?? this.modeId,
      status: status ?? this.status,
      sound: sound ?? this.sound,
      sessionOverride: sessionOverride ?? this.sessionOverride,
      wasManuallyPaused: wasManuallyPaused ?? this.wasManuallyPaused,
      available: available ?? this.available,
      errorMessage: identical(errorMessage, _noError)
          ? this.errorMessage
          : errorMessage as String?,
      lifecycleState: identical(lifecycleState, _noLifecycle)
          ? this.lifecycleState
          : lifecycleState as AppLifecycleState?,
    );
  }

  static const Object _noLifecycle = Object();
  static const Object _noError = Object();

  @override
  int get hashCode => Object.hash(
    modeId,
    status,
    sound,
    sessionOverride,
    wasManuallyPaused,
    available,
    errorMessage,
    lifecycleState,
  );

  @override
  bool operator ==(Object other) {
    return other is WhiteNoisePlaybackState &&
        other.modeId == modeId &&
        other.status == status &&
        other.sound == sound &&
        other.sessionOverride == sessionOverride &&
        other.wasManuallyPaused == wasManuallyPaused &&
        other.available == available &&
        other.errorMessage == errorMessage &&
        other.lifecycleState == lifecycleState;
  }
}

abstract class WhiteNoiseAudioHandle {
  Future<void> configureSession();
  Future<void> load(AlarmSound sound, double volume);
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioWhiteNoiseHandle implements WhiteNoiseAudioHandle {
  JustAudioWhiteNoiseHandle() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> configureSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    await _player.setLoopMode(LoopMode.one);
  }

  @override
  Future<void> dispose() async {
    await _player.dispose();
  }

  @override
  Future<void> load(AlarmSound sound, double volume) async {
    await sound.when(
      systemRingtone: (ringtoneId, loop) async {
        // White noise only uses app assets; fallback to silence.
        await _player.stop();
      },
      appAsset: (assetPath, loop) async {
        await _player.setAsset(assetPath);
        await _player.setVolume(volume.clamp(0.0, 1.0));
      },
      fileUri: (uri, loop) async {
        await _player.setFilePath(uri);
        await _player.setVolume(volume.clamp(0.0, 1.0));
      },
    );
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> stop() => _player.stop();
}

class WhiteNoisePlaybackController extends Notifier<WhiteNoisePlaybackState> {
  WhiteNoisePlaybackController();

  WhiteNoiseAudioHandle? _audio;
  Mode? _mode;
  AlarmSound? _currentSound;
  double _volume = 0.8;
  bool _pausedBySession = false;

  @override
  WhiteNoisePlaybackState build() {
    _audio = ref.read(whiteNoiseAudioHandleProvider);
    ref.onDispose(() async {
      await _audio?.dispose();
      _audio = null;
    });
    _pausedBySession = false;
    return const WhiteNoisePlaybackState();
  }

  Future<void> prepareFromMode(
    Mode mode, {
    bool startImmediately = true,
  }) async {
    _mode = mode;
    _volume = mode.whiteNoiseVolume;
    _currentSound = mode.whiteNoiseSound ?? _defaultSound();
    _pausedBySession = false;

    final bool hasSound = _currentSound != null;
    final bool shouldStart = mode.whiteNoise && startImmediately && hasSound;
    final bool isAvailable = mode.whiteNoise && hasSound;

    state = state.copyWith(
      modeId: mode.id,
      sound: _currentSound,
      sessionOverride: false,
      available: isAvailable,
      status: shouldStart
          ? WhiteNoiseStatus.preparing
          : WhiteNoiseStatus.paused,
      wasManuallyPaused: !shouldStart,
      errorMessage: null,
    );

    if (!isAvailable) {
      return;
    }

    try {
      await _ensureConfigured();
      await _ensureSoundLoaded();
      if (shouldStart) {
        final Future<void>? playFuture = _audio?.play();
        state = state.copyWith(
          status: WhiteNoiseStatus.playing,
          wasManuallyPaused: false,
          errorMessage: null,
        );
        playFuture?.catchError((Object error, StackTrace stackTrace) {
          _handleAudioError(error, stackTrace, context: 'prepare');
        });
      } else {
        state = state.copyWith(
          status: WhiteNoiseStatus.paused,
          errorMessage: null,
        );
      }
    } catch (error, stackTrace) {
      _handleAudioError(error, stackTrace, context: 'prepare');
    }
  }

  Future<void> togglePlayback() async {
    if (!state.canControl) {
      return;
    }
    if (state.status == WhiteNoiseStatus.playing) {
      await _audio?.pause();
      state = state.copyWith(
        status: WhiteNoiseStatus.paused,
        wasManuallyPaused: true,
      );
      _pausedBySession = false;
      return;
    }
    try {
      await _ensureConfigured();
      await _ensureSoundLoaded();
      final Future<void>? playFuture = _audio?.play();
      state = state.copyWith(
        status: WhiteNoiseStatus.playing,
        wasManuallyPaused: false,
        errorMessage: null,
      );
      _pausedBySession = false;
      playFuture?.catchError((Object error, StackTrace stackTrace) {
        _handleAudioError(error, stackTrace, context: 'toggle');
      });
    } catch (error, stackTrace) {
      _handleAudioError(error, stackTrace, context: 'toggle');
    }
  }

  Future<void> selectSound(AlarmSound sound, {bool sessionOnly = true}) async {
    if (!state.canControl) {
      return;
    }
    try {
      _currentSound = sound;
      await _ensureConfigured();
      await _audio?.load(sound, _volume);
      if (state.status == WhiteNoiseStatus.playing) {
        final Future<void>? playFuture = _audio?.play();
        playFuture?.catchError((Object error, StackTrace stackTrace) {
          _handleAudioError(error, stackTrace, context: 'select_sound');
        });
      }
      state = state.copyWith(
        sound: sound,
        sessionOverride: sessionOnly,
        errorMessage: null,
      );
    } catch (error, stackTrace) {
      _handleAudioError(error, stackTrace, context: 'select_sound');
    }
  }

  Future<void> handleModeUpdate(Mode mode) async {
    final previousMode = _mode;
    final AlarmSound? previousSound = _currentSound;
    final double previousVolume = _volume;
    _mode = mode;
    _volume = mode.whiteNoiseVolume;
    if (!(mode.whiteNoise) && (previousMode?.whiteNoise ?? false)) {
      await _audio?.pause();
      _currentSound = mode.whiteNoiseSound ?? _currentSound;
      state = state.copyWith(
        status: WhiteNoiseStatus.paused,
        wasManuallyPaused: true,
        sound: _currentSound,
        sessionOverride: false,
        available: false,
        errorMessage: null,
      );
      _pausedBySession = false;
      return;
    }
    if (mode.whiteNoise && (!state.canControl || state.modeId != mode.id)) {
      final bool previouslyEnabled = previousMode?.whiteNoise ?? false;
      await prepareFromMode(mode, startImmediately: previouslyEnabled);
      if (!previouslyEnabled) {
        state = state.copyWith(
          status: WhiteNoiseStatus.paused,
          wasManuallyPaused: true,
        );
      }
      return;
    }
      if (!state.sessionOverride && mode.whiteNoiseSound != null) {
        final bool soundChanged = mode.whiteNoiseSound != previousSound;
        final bool volumeChanged = (previousVolume - _volume).abs() > 0.0001;
        if (soundChanged) {
          _currentSound = mode.whiteNoiseSound;
      }
      if (state.status == WhiteNoiseStatus.playing &&
          _currentSound != null &&
          (soundChanged || volumeChanged)) {
        try {
          await _audio?.load(_currentSound!, _volume);
          final Future<void>? playFuture = _audio?.play();
          playFuture?.catchError((Object error, StackTrace stackTrace) {
            _handleAudioError(error, stackTrace, context: 'mode_update');
          });
        } catch (error, stackTrace) {
          _handleAudioError(error, stackTrace, context: 'mode_update');
          return;
        }
      }
      if (soundChanged) {
        state = state.copyWith(sound: _currentSound);
      }
    }
  }

  void handleLifecycleChange(AppLifecycleState stateChange) {
    state = state.copyWith(lifecycleState: stateChange);
  }

  Future<void> stopAndReset() async {
    await _audio?.stop();
    _mode = null;
    _currentSound = null;
    _pausedBySession = false;
    state = const WhiteNoisePlaybackState();
  }

  Future<void> pauseForSession() async {
    if (!state.canControl ||
        state.status != WhiteNoiseStatus.playing ||
        state.wasManuallyPaused) {
      _pausedBySession = false;
      return;
    }
    try {
      await _audio?.pause();
      _pausedBySession = true;
      state = state.copyWith(status: WhiteNoiseStatus.paused);
    } catch (error, stackTrace) {
      _pausedBySession = false;
      _handleAudioError(error, stackTrace, context: 'session_pause');
    }
  }

  Future<void> resumeFromSessionPause() async {
    if (!_pausedBySession || state.wasManuallyPaused || !state.canControl) {
      _pausedBySession = false;
      return;
    }
    try {
      await _ensureConfigured();
      await _ensureSoundLoaded();
      final Future<void>? playFuture = _audio?.play();
      state = state.copyWith(
        status: WhiteNoiseStatus.playing,
        errorMessage: null,
      );
      _pausedBySession = false;
      playFuture?.catchError((Object error, StackTrace stackTrace) {
        _handleAudioError(error, stackTrace, context: 'session_resume');
      });
    } catch (error, stackTrace) {
      _pausedBySession = false;
      _handleAudioError(error, stackTrace, context: 'session_resume');
    }
  }

  Future<void> _ensureConfigured() async {
    _audio ??= ref.read(whiteNoiseAudioHandleProvider);
    await _audio?.configureSession();
  }

  Future<void> _ensureSoundLoaded() async {
    _currentSound ??= _mode?.whiteNoiseSound ?? _defaultSound();
    if (_currentSound != null) {
      await _audio?.load(_currentSound!, _volume);
    }
  }

  AlarmSound? _defaultSound() {
    final sounds = AppAssetSoundService.getWhiteNoiseSounds();
    if (sounds.isEmpty) {
      return null;
    }
    final asset = sounds.first;
    return AlarmSound.appAsset(assetPath: asset.assetPath);
  }

  void _handleAudioError(
    Object error,
    StackTrace stackTrace, {
    required String context,
  }) {
    debugPrint('WhiteNoisePlaybackController ($context) failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    state = state.copyWith(
      status: WhiteNoiseStatus.error,
      available: false,
      wasManuallyPaused: true,
      errorMessage: 'White noise unavailable. Try again.',
    );
  }
}

final whiteNoiseAudioHandleProvider = Provider<WhiteNoiseAudioHandle>(
  (ref) => JustAudioWhiteNoiseHandle(),
);

final whiteNoisePlaybackControllerProvider =
    NotifierProvider<WhiteNoisePlaybackController, WhiteNoisePlaybackState>(
      WhiteNoisePlaybackController.new,
    );
