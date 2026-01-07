import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer.dart';
import 'package:willup/features/sleep_timer/services/media_controller_service.dart';
import 'package:willup/features/sleep_timer/services/sleep_timer_notification_service.dart';
import 'package:willup/features/sleep_timer/services/sleep_timer_persistence_service.dart';
import 'package:willup/features/sleep_timer/services/sleep_timer_background_service.dart';
import 'package:willup/features/sleep_timer/services/sleep_timer_foreground_white_noise_service.dart';

/// Controller for managing sleep timer state and lifecycle
///
/// State machine: IDLE -> ACTIVE -> COMPLETED -> IDLE
/// In ACTIVE state, can also transition directly back to IDLE via stopTimer()
class SleepTimerController extends Notifier<SleepTimer> {
  Timer? _countdownTimer;
  final MediaControllerService _mediaController = MediaControllerService();

  @override
  SleepTimer build() {
    // Initialize with idle state
    ref.onDispose(() {
      _countdownTimer?.cancel();
    });
    return SleepTimer.idle();
  }

  /// Restores any active timer from persistent storage on app launch
  ///
  /// This should be called during app initialization to recover state
  /// after app restart or termination.
  Future<void> restoreFromPersistence() async {
    try {
      final persisted = await SleepTimerPersistenceService.instance.load();
      if (persisted == null) {
        debugPrint('No persisted sleep timer found');
        return;
      }

      if (!persisted.isActive) {
        // Timer was not active, clear it
        await SleepTimerPersistenceService.instance.clear();
        debugPrint('Cleared inactive persisted timer');
        return;
      }

      final now = DateTime.now();
      final endTime = persisted.startedAt!.add(persisted.duration);

      // Check if timer already completed
      if (now.isAfter(endTime)) {
        debugPrint('Persisted timer already completed, finalizing');
        // Timer has completed while app was closed
        await _finalizeCompletedTimer();
        return;
      }

      // Timer still active, restore it
      debugPrint('Restoring active sleep timer');
      state = persisted;

      // Re-schedule background completion for the remaining time so the timer
      // can finish even if the app or isolate is killed again.
      try {
        final endTime = persisted.startedAt!.add(persisted.duration);
        await SleepTimerBackgroundService.scheduleCompletion(endTime);
        debugPrint('Re-scheduled background completion after restore');
      } catch (e) {
        debugPrint('Failed to re-schedule background completion: $e');
      }

      // Restart white noise if it was playing
      await _startWhiteNoisePlayback();

      // Restart countdown ticker
      _startCountdownTicker();

      debugPrint(
        'Sleep timer restored: ${state.remaining.inMinutes} minutes remaining',
      );
    } catch (e) {
      debugPrint('Failed to restore sleep timer from persistence: $e');
      // Clear potentially corrupted state
      await SleepTimerPersistenceService.instance.clear();
    }
  }

  /// Finalizes a timer that completed while the app was closed
  Future<void> _finalizeCompletedTimer() async {
    // Cancel scheduled background completion
    try {
      await SleepTimerBackgroundService.cancel();
    } catch (e) {
      debugPrint('Failed to cancel background completion: $e');
    }

    // Clear persisted state
    try {
      await SleepTimerPersistenceService.instance.clear();
    } catch (e) {
      debugPrint('Failed to clear persisted state: $e');
    }

    // Ensure white noise service is stopped
    await _stopWhiteNoisePlayback();

    // Attempt to stop external media (best effort)
    if (_mediaController.isSupported) {
      try {
        await _mediaController.stopAllMedia();
      } catch (e) {
        debugPrint('Failed to stop external media: $e');
      }
    }

    // Show completion notification
    try {
      await SleepTimerNotificationService.showCompletionNotification();
    } catch (e) {
      debugPrint('Failed to show completion notification: $e');
    }

    debugPrint('Finalized completed sleep timer');
  }

  /// Starts the sleep timer with current configuration
  ///
  /// Transitions from IDLE -> ACTIVE
  /// Starts countdown timer that ticks every second
  Future<void> startTimer() async {
    if (state.isActive) {
      debugPrint('Timer already active, ignoring start request');
      return;
    }

    debugPrint(
      'Sleep timer start requested: duration=${state.duration.inSeconds}s '
      'whiteNoise=${state.playWhiteNoise} sound=${state.whiteNoiseSound}',
    );

    // Start the timer
    final now = DateTime.now();
    state = state.copyWith(startedAt: now, tick: 0);

    // Persist the active timer state
    try {
      await SleepTimerPersistenceService.instance.save(state);
      debugPrint('Sleep timer state persisted');
    } catch (e) {
      debugPrint('Failed to persist sleep timer state: $e');
    }

    // Schedule background completion trigger
    try {
      final endTime = now.add(state.duration);
      await SleepTimerBackgroundService.scheduleCompletion(endTime);
      debugPrint(
        'Background completion scheduled for ${endTime.toIso8601String()}',
      );
    } catch (e) {
      debugPrint('Failed to schedule background completion: $e');
    }

    // Start white noise playback if configured using existing WhiteNoisePlaybackController
    await _startWhiteNoisePlayback();

    // Start countdown ticker
    _startCountdownTicker();

    debugPrint('Sleep timer started: ${state.duration.inMinutes} minutes');
  }

  /// Stops the timer early
  ///
  /// Transitions from ACTIVE -> IDLE
  /// Does NOT stop external media (only on completion)
  Future<void> stopTimer() async {
    if (!state.isActive) {
      debugPrint('Timer not active, ignoring stop request');
      return;
    }

    debugPrint('Sleep timer stop requested');

    _countdownTimer?.cancel();
    _countdownTimer = null;

    // Cancel scheduled background completion
    try {
      await SleepTimerBackgroundService.cancel();
      debugPrint('Background completion canceled');
    } catch (e) {
      debugPrint('Failed to cancel background completion: $e');
    }

    // Clear persisted state
    try {
      await SleepTimerPersistenceService.instance.clear();
      debugPrint('Sleep timer state cleared from persistence');
    } catch (e) {
      debugPrint('Failed to clear persisted state: $e');
    }

    // Stop white noise playback
    await _stopWhiteNoisePlayback();

    // Reset to idle state, preserving configuration
    state = state.copyWith(startedAt: null, tick: 0);

    debugPrint('Sleep timer stopped early by user');
  }

  /// Updates timer duration (only when not active)
  void setDuration(Duration duration) {
    if (state.isActive) {
      debugPrint('Cannot change duration while timer is active');
      return;
    }

    state = state.copyWith(duration: duration);
    debugPrint('Sleep timer duration updated: ${duration.inMinutes} minutes');
  }

  /// Updates white noise configuration (only when not active)
  void setWhiteNoise({
    required bool enabled,
    AlarmSound? sound,
    double? volume,
  }) {
    if (state.isActive) {
      debugPrint('Cannot change white noise settings while timer is active');
      return;
    }

    state = state.copyWith(
      playWhiteNoise: enabled,
      whiteNoiseSound: sound,
      whiteNoiseVolume: volume,
    );

    debugPrint(
      'White noise settings updated: enabled=$enabled, sound=${sound?.toString()}, volume=$volume',
    );
  }

  /// Starts white noise for the sleep timer based on platform capabilities.
  Future<void> _startWhiteNoisePlayback() async {
    if (!state.playWhiteNoise || state.whiteNoiseSound == null) return;

    // On Android, prefer the foreground service so playback survives app kill.
    if (Platform.isAndroid) {
      final started = await SleepTimerForegroundWhiteNoiseService.start(
        state.whiteNoiseSound!,
        state.whiteNoiseVolume,
      );
      if (started) return;
    }

    // Fallback: reuse existing white noise controller (non-Android platforms).
    try {
      final sleepTimerMode = Mode.create(
        name: 'Sleep Timer',
        type: ModeType.custom,
        whiteNoise: true,
        whiteNoiseSound: state.whiteNoiseSound,
        whiteNoiseVolume: state.whiteNoiseVolume,
        duration: state.duration,
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(), // Sleep timer has no schedule
      ).copyWith(id: 'sleep_timer');

      final whiteNoiseController = ref.read(
        whiteNoisePlaybackControllerProvider.notifier,
      );
      await whiteNoiseController.prepareFromMode(
        sleepTimerMode,
        startImmediately: true,
      );
    } catch (e) {
      debugPrint('Failed to start white noise: $e');
    }
  }

  /// Stops any white noise playback associated with the sleep timer.
  Future<void> _stopWhiteNoisePlayback() async {
    if (Platform.isAndroid) {
      await SleepTimerForegroundWhiteNoiseService.stop();
    }

    final whiteNoiseController = ref.read(
      whiteNoisePlaybackControllerProvider.notifier,
    );
    final whiteNoiseState = ref.read(whiteNoisePlaybackControllerProvider);
    if (whiteNoiseState.isPlaying && whiteNoiseState.modeId == 'sleep_timer') {
      await whiteNoiseController.togglePlayback();
    }
  }

  /// Internal countdown ticker
  ///
  /// Updates state every second and checks for completion
  void _startCountdownTicker() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      debugPrint(
        'Sleep timer tick: remaining=${state.remaining.inSeconds}s '
        'progress=${(state.progress * 100).toStringAsFixed(1)}%',
      );
      // Force state update to trigger UI refresh with new remaining time
      state = state.copyWith(tick: state.tick + 1);

      // Check if timer has completed
      if (state.isComplete) {
        _onTimerComplete();
      }
    });
  }

  /// Handles timer completion
  ///
  /// Transitions from ACTIVE -> IDLE
  /// Stops white noise and attempts to stop external media
  Future<void> _onTimerComplete() async {
    debugPrint('Sleep timer completed');

    // Cancel ticker
    _countdownTimer?.cancel();
    _countdownTimer = null;

    // Cancel scheduled background completion (if not already triggered)
    try {
      await SleepTimerBackgroundService.cancel();
      debugPrint('Background completion canceled');
    } catch (e) {
      debugPrint('Failed to cancel background completion: $e');
    }

    // Clear persisted state
    try {
      await SleepTimerPersistenceService.instance.clear();
      debugPrint('Sleep timer state cleared from persistence');
    } catch (e) {
      debugPrint('Failed to clear persisted state: $e');
    }

    // Stop white noise playback
    await _stopWhiteNoisePlayback();

    // Attempt to stop external media
    if (_mediaController.isSupported) {
      final success = await _mediaController.stopAllMedia();
      if (success) {
        debugPrint('Successfully stopped external media');
      } else {
        debugPrint('Failed to stop external media or no active sessions');
      }
    } else {
      debugPrint('Media control not supported on this platform');
    }

    // Show completion notification
    await SleepTimerNotificationService.showCompletionNotification();

    // Reset to idle state
    state = state.copyWith(startedAt: null, tick: 0);
  }
}
