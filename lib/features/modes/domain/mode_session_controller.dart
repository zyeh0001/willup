import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/data/mode_session_store.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/active_mode_session.dart';
import 'package:willup/features/modes/domain/app_blocker_session_manager.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';
import 'package:willup/features/modes/domain/mode_schedule_coordinator.dart';
import 'package:willup/features/modes/services/mode_session_notification_service.dart';
import 'package:willup/core/services/do_not_disturb_service.dart';
import 'package:willup/core/services/media_controller_service.dart';

class ModeSessionState {
  const ModeSessionState({
    this.active,
    this.mode,
    this.permissionSnapshot,
    this.recentBlocks = const <BlockAttemptLog>[],
    this.errorMessage,
    this.restoring = false,
    this.isPaused = false,
    this.doNotDisturbActive,
    this.doNotDisturbAccessGranted,
    this.externalAudioPaused = false,
  });

  static const Object _unset = Object();

  final ActiveModeSession? active;
  final Mode? mode;
  final PermissionSnapshot? permissionSnapshot;
  final List<BlockAttemptLog> recentBlocks;
  final String? errorMessage;
  final bool restoring;
  final bool isPaused;
  final bool? doNotDisturbActive;
  final bool? doNotDisturbAccessGranted;
  final bool externalAudioPaused;

  bool get isActive => active != null && mode != null;

  Duration get remaining {
    if (active == null) {
      return Duration.zero;
    }
    return active!.remaining;
  }

  ModeSessionState copyWith({
    ActiveModeSession? active,
    Mode? mode,
    PermissionSnapshot? permissionSnapshot,
    List<BlockAttemptLog>? recentBlocks,
    Object? errorMessage = _unset,
    bool? restoring,
    bool? isPaused,
    bool? doNotDisturbActive,
    bool? doNotDisturbAccessGranted,
    bool? externalAudioPaused,
  }) {
    return ModeSessionState(
      active: active ?? this.active,
      mode: mode ?? this.mode,
      permissionSnapshot: permissionSnapshot ?? this.permissionSnapshot,
      recentBlocks: recentBlocks ?? this.recentBlocks,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      restoring: restoring ?? this.restoring,
      isPaused: isPaused ?? this.isPaused,
      doNotDisturbActive: doNotDisturbActive ?? this.doNotDisturbActive,
      doNotDisturbAccessGranted:
          doNotDisturbAccessGranted ?? this.doNotDisturbAccessGranted,
      externalAudioPaused: externalAudioPaused ?? this.externalAudioPaused,
    );
  }

  ModeSessionState clearError() => copyWith(errorMessage: null);
}

final modeSessionControllerProvider =
    NotifierProvider<ModeSessionController, ModeSessionState>(
      ModeSessionController.new,
    );

class ModeSessionController extends Notifier<ModeSessionState> {
  final ModeSessionStore _store = ModeSessionStore.instance;
  late final AppBlockerSessionManager _sessionManager;
  StreamSubscription<BlockAttemptLog>? _blockSubscription;
  StreamSubscription<String?>? _nativeStopSubscription;
  bool _initialized = false;
  Timer? _expirationTimer;
  final DoNotDisturbService _doNotDisturb = DoNotDisturbService.instance;
  final MediaControllerService _mediaController = MediaControllerService();
  int? _previousDoNotDisturbFilter;
  WhiteNoisePlaybackController get _whiteNoise =>
      ref.read(whiteNoisePlaybackControllerProvider.notifier);

  bool get _supportsDoNotDisturb =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _cancelBlockEvents() async {
    await _blockSubscription?.cancel();
    _blockSubscription = null;
  }

  @override
  ModeSessionState build() {
    _sessionManager = AppBlockerSessionManager();
    _nativeStopSubscription = _sessionManager.sessionStoppedEvents().listen(
      _handleNativeStop,
    );
    ref.onDispose(() async {
      await _nativeStopSubscription?.cancel();
      await _cancelBlockEvents();
      await _sessionManager.dispose();
      _cancelExpirationTimer();
    });
    return const ModeSessionState(restoring: true);
  }

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    await _restoreFromStore();
  }

  Future<void> start(Mode mode) async {
    if (state.active != null && state.active!.modeId != mode.id) {
      await stop();
    }
    state = state.copyWith(restoring: true, errorMessage: null);
    await _prepareDoNotDisturbForStart(mode);
    final AppBlockerSettings sanitized = _sanitizeSettings(mode.appBlocker);
    PermissionSnapshot snapshot = sanitized.permissionState;

    if (sanitized.enabled) {
      try {
        await _sessionManager.hideForegroundNotification(modeId: mode.id);
        snapshot = await _sessionManager.startSession(
          modeId: mode.id,
          settings: sanitized,
          strictMode: mode.strictMode,
          modeName: mode.name,
        );
        if (!snapshot.allGranted) {
          state = ModeSessionState(
            permissionSnapshot: snapshot,
            active: null,
            mode: mode,
            recentBlocks: const <BlockAttemptLog>[],
            errorMessage:
                'Grant usage, notification, and accessibility permissions to start the session.',
            restoring: false,
            externalAudioPaused: state.externalAudioPaused,
            isPaused: false,
          );
          await _sessionManager.stopSession(mode.id);
          return;
        }
        _listenToBlockEvents();
      } catch (error, stackTrace) {
        debugPrint('ModeSessionController.start failed: $error');
        debugPrintStack(stackTrace: stackTrace);
        state = state.copyWith(
          restoring: false,
          errorMessage: 'Unable to start the session. Try again.',
        );
        return;
      }
    } else {
      await _sessionManager.showForegroundNotification(
        modeId: mode.id,
        modeName: mode.name,
        strictMode: mode.strictMode,
      );
      await _cancelBlockEvents();
    }

    try {
      final ActiveModeSession session = ActiveModeSession(
        modeId: mode.id,
        startedAt: DateTime.now(),
        duration: mode.duration,
        strictMode: mode.strictMode,
        doNotDisturbFilter: _previousDoNotDisturbFilter,
      );
      await _store.save(session);
      state = ModeSessionState(
        active: session,
        mode: mode,
        permissionSnapshot: snapshot,
        recentBlocks: const <BlockAttemptLog>[],
        restoring: false,
        doNotDisturbActive: state.doNotDisturbActive,
        doNotDisturbAccessGranted: state.doNotDisturbAccessGranted,
        externalAudioPaused: false,
        isPaused: false,
      );
      _scheduleExpiration(session);
      unawaited(_primeWhiteNoise(mode));
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController.start failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      state = state.copyWith(
        restoring: false,
        errorMessage: 'Unable to start the session. Try again.',
      );
    }
  }

  Future<void> stop({bool naturalEnd = false}) async {
    final ActiveModeSession? session = state.active;
    final String? modeName = state.mode?.name;

    if (session != null) {
      try {
        await _sessionManager.stopSession(session.modeId);
      } catch (error, stackTrace) {
        debugPrint('ModeSessionController.stop failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
    await _store.clear();
    await _cancelBlockEvents();
    final int? filterToRestore =
        _previousDoNotDisturbFilter ?? session?.doNotDisturbFilter;
    if (filterToRestore != null) {
      await _restoreDoNotDisturb(filterToRestore);
    } else {
      await _refreshDoNotDisturbState();
    }
    _previousDoNotDisturbFilter = null;
    _cancelExpirationTimer();
    if (session != null) {
      await _sessionManager.hideForegroundNotification(modeId: session.modeId);
    }
    // Stop white noise and external music BEFORE clearing state
    await _stopWhiteNoise();
    await _stopExternalMusic();
    state = const ModeSessionState(restoring: false);

    // Show notification when session ends naturally (timer expired)
    if (naturalEnd && modeName != null) {
      await ModeSessionNotificationService.showCompletionNotification(modeName);
    }

    // Reschedule the mode for its next occurrence so recurring schedules
    // continue to fire after the session completes.
    if (session != null) {
      final mode = ModesRepository.instance.getById(session.modeId);
      if (mode != null && mode.schedule.enabled) {
        await ModeScheduleCoordinator.instance.syncMode(mode);
      }
    }
  }

  Future<void> refreshMode() async {
    final ActiveModeSession? session = state.active;
    if (session == null) {
      return;
    }
    final Mode? mode = ModesRepository.instance.getById(session.modeId);
    if (mode == null) {
      await stop();
      return;
    }
    state = state.copyWith(mode: mode, isPaused: session.isPaused);
    await _syncWhiteNoise(mode);
    await _refreshDoNotDisturbState();
    _scheduleExpiration(session);
  }

  Future<void> ensureSessionActive() async {
    final ActiveModeSession? session = state.active;
    if (session == null) {
      return;
    }
    final Mode? mode = ModesRepository.instance.getById(session.modeId);
    if (mode == null) {
      await stop();
      return;
    }
    state = state.copyWith(mode: mode, isPaused: session.isPaused);
    await _syncWhiteNoise(mode);
    await _refreshDoNotDisturbState();
    if (session.isExpired) {
      await stop(naturalEnd: true);
      return;
    }
    _scheduleExpiration(session);
    final AppBlockerSettings sanitized = _sanitizeSettings(mode.appBlocker);
    if (!sanitized.enabled) {
      await _sessionManager.showForegroundNotification(
        modeId: session.modeId,
        modeName: mode.name,
        strictMode: session.strictMode,
      );
      await _cancelBlockEvents();
      state = state.copyWith(
        permissionSnapshot: sanitized.permissionState,
        errorMessage: null,
      );
      return;
    }
    try {
      final PermissionSnapshot snapshot = await _sessionManager.startSession(
        modeId: session.modeId,
        settings: sanitized,
        strictMode: session.strictMode,
        modeName: mode.name,
      );
      if (!snapshot.allGranted) {
        state = state.copyWith(
          permissionSnapshot: snapshot,
          errorMessage:
              'Permissions were revoked. Open the session to resolve.',
        );
      } else {
        state = state.copyWith(
          permissionSnapshot: snapshot,
          errorMessage: null,
        );
      }
      _listenToBlockEvents();
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController.ensureSessionActive failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      state = state.copyWith(
        errorMessage:
            'Unable to resume the blocker. Open the session to retry.',
      );
    }
  }

  Future<void> _restoreFromStore() async {
    try {
      final ActiveModeSession? saved = await _store.load();
      if (saved == null) {
        state = const ModeSessionState(restoring: false);
        return;
      }
      final Mode? mode = ModesRepository.instance.getById(saved.modeId);
      if (mode == null) {
        await _store.clear();
        state = const ModeSessionState(restoring: false);
        return;
      }
      if (saved.isExpired) {
        await stop(naturalEnd: true);
        return;
      }

      await _restoreDoNotDisturbForSession(mode, saved);

      final AppBlockerSettings sanitized = _sanitizeSettings(mode.appBlocker);
      if (!sanitized.enabled) {
        await _sessionManager.showForegroundNotification(
          modeId: saved.modeId,
          modeName: mode.name,
          strictMode: saved.strictMode,
        );
        await _cancelBlockEvents();
        state = ModeSessionState(
          active: saved,
          mode: mode,
          permissionSnapshot: sanitized.permissionState,
          recentBlocks: const <BlockAttemptLog>[],
          restoring: false,
          doNotDisturbActive: state.doNotDisturbActive,
          doNotDisturbAccessGranted: state.doNotDisturbAccessGranted,
          externalAudioPaused: state.externalAudioPaused,
          isPaused: saved.isPaused,
        );
        _scheduleExpiration(saved);
        unawaited(_primeWhiteNoise(mode));
        return;
      }

      final PermissionSnapshot snapshot = await _sessionManager.startSession(
        modeId: saved.modeId,
        settings: sanitized,
        strictMode: saved.strictMode,
        modeName: mode.name,
      );
      if (!snapshot.allGranted) {
        state = ModeSessionState(
          active: saved,
          mode: mode,
          permissionSnapshot: snapshot,
          recentBlocks: const <BlockAttemptLog>[],
          restoring: false,
          errorMessage:
              'Permissions were revoked. Open the session to finish setup.',
          doNotDisturbActive: state.doNotDisturbActive,
          doNotDisturbAccessGranted: state.doNotDisturbAccessGranted,
          externalAudioPaused: state.externalAudioPaused,
          isPaused: saved.isPaused,
        );
        _scheduleExpiration(saved);
      } else {
        state = ModeSessionState(
          active: saved,
          mode: mode,
          permissionSnapshot: snapshot,
          recentBlocks: await _sessionManager.loadLogs(saved.modeId),
          restoring: false,
          doNotDisturbActive: state.doNotDisturbActive,
          doNotDisturbAccessGranted: state.doNotDisturbAccessGranted,
          externalAudioPaused: state.externalAudioPaused,
          isPaused: saved.isPaused,
        );
        _scheduleExpiration(saved);
        _listenToBlockEvents();
        unawaited(_primeWhiteNoise(mode));
      }
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController.restore failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      state = const ModeSessionState(restoring: false);
    }
  }

  void _listenToBlockEvents() {
    _blockSubscription ??= _sessionManager.events.listen((BlockAttemptLog log) {
      final List<BlockAttemptLog> updated = <BlockAttemptLog>[
        log,
        ...state.recentBlocks,
      ];
      const int maxEntries = 20;
      final List<BlockAttemptLog> limited = updated.length > maxEntries
          ? updated.sublist(0, maxEntries)
          : updated;
      state = state.copyWith(recentBlocks: limited);
    });
  }

  Future<void> _handleNativeStop(String? modeId) async {
    final ActiveModeSession? session = state.active;
    if (session == null) {
      return;
    }
    if (modeId != null && session.modeId != modeId) {
      return;
    }

    try {
      await _sessionManager.stopSession(session.modeId, notifyNative: false);
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: native stop sync failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    await _store.clear();
    await _cancelBlockEvents();
    final int? filterToRestore =
        _previousDoNotDisturbFilter ?? session.doNotDisturbFilter;
    if (filterToRestore != null) {
      await _restoreDoNotDisturb(filterToRestore);
    } else {
      await _refreshDoNotDisturbState();
    }
    _previousDoNotDisturbFilter = null;
    _cancelExpirationTimer();
    // Stop white noise and external music BEFORE clearing state
    await _stopWhiteNoise();
    await _stopExternalMusic();
    state = const ModeSessionState(restoring: false);
  }

  void _scheduleExpiration(ActiveModeSession session) {
    _cancelExpirationTimer();
    if (session.isPaused) {
      return;
    }
    final Duration remaining = session.remaining;
    if (remaining <= Duration.zero) {
      unawaited(stop(naturalEnd: true));
      return;
    }
    _expirationTimer = Timer(remaining, () async {
      if (state.active?.modeId != session.modeId) {
        return;
      }
      await stop(naturalEnd: true);
    });
  }

  void _cancelExpirationTimer() {
    _expirationTimer?.cancel();
    _expirationTimer = null;
  }

  Future<void> _prepareDoNotDisturbForStart(Mode mode) async {
    if (!_supportsDoNotDisturb) {
      _previousDoNotDisturbFilter = null;
      state = state.copyWith(
        doNotDisturbActive: false,
        doNotDisturbAccessGranted: false,
      );
      return;
    }
    try {
      final DoNotDisturbState current = await _doNotDisturb.getState();
      _previousDoNotDisturbFilter = current.interruptionFilter;
      DoNotDisturbState effective = current;
      if (mode.doNotDisturb && current.accessGranted && !current.enabled) {
        effective = await _doNotDisturb.setEnabled(true);
      }
      state = state.copyWith(
        doNotDisturbActive: effective.enabled,
        doNotDisturbAccessGranted: effective.accessGranted,
      );
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: DND start failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _restoreDoNotDisturbForSession(
    Mode mode,
    ActiveModeSession saved,
  ) async {
    if (!_supportsDoNotDisturb) {
      _previousDoNotDisturbFilter = null;
      state = state.copyWith(
        doNotDisturbActive: false,
        doNotDisturbAccessGranted: false,
      );
      return;
    }
    try {
      final DoNotDisturbState current = await _doNotDisturb.getState();
      _previousDoNotDisturbFilter =
          saved.doNotDisturbFilter ?? current.interruptionFilter;
      DoNotDisturbState effective = current;
      if (mode.doNotDisturb && current.accessGranted && !current.enabled) {
        effective = await _doNotDisturb.setEnabled(true);
      }
      state = state.copyWith(
        doNotDisturbActive: effective.enabled,
        doNotDisturbAccessGranted: effective.accessGranted,
      );
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: DND restore failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _refreshDoNotDisturbState() async {
    if (!_supportsDoNotDisturb) {
      state = state.copyWith(
        doNotDisturbActive: false,
        doNotDisturbAccessGranted: false,
      );
      return;
    }
    try {
      final DoNotDisturbState current = await _doNotDisturb.getState();
      state = state.copyWith(
        doNotDisturbActive: current.enabled,
        doNotDisturbAccessGranted: current.accessGranted,
      );
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: DND refresh failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _restoreDoNotDisturb(int? filter) async {
    if (!_supportsDoNotDisturb) {
      return;
    }
    if (filter == null) {
      await _refreshDoNotDisturbState();
      return;
    }
    try {
      await _doNotDisturb.setInterruptionFilter(filter);
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: DND restore failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      await _refreshDoNotDisturbState();
    }
  }

  AppBlockerSettings _sanitizeSettings(AppBlockerSettings settings) {
    if (settings.blockedTargets.isEmpty) {
      return settings.copyWith(enabled: false);
    }
    return settings;
  }

  Future<void> _primeWhiteNoise(Mode? mode) async {
    if (mode == null || !mode.whiteNoise) {
      return;
    }
    try {
      await _whiteNoise.prepareFromMode(mode);
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: white noise prep failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _syncWhiteNoise(Mode? mode) async {
    if (mode == null) {
      return;
    }
    try {
      await _whiteNoise.handleModeUpdate(mode);
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: white noise sync failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _stopWhiteNoise() async {
    try {
      await _whiteNoise.stopAndReset();
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: white noise stop failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _stopExternalMusic() async {
    final Mode? mode = state.mode;
    if (mode == null || mode.externalMusicSource == null) {
      return;
    }

    try {
      await _mediaController.stopAllMedia();
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: external music stop failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    state = state.copyWith(externalAudioPaused: false);
  }

  Future<DoNotDisturbState?> toggleDoNotDisturb() async {
    if (!_supportsDoNotDisturb) {
      return null;
    }
    try {
      final DoNotDisturbState current = await _doNotDisturb.getState();
      if (!current.accessGranted) {
        state = state.copyWith(
          doNotDisturbActive: current.enabled,
          doNotDisturbAccessGranted: false,
        );
        return current;
      }
      _previousDoNotDisturbFilter ??=
          state.active?.doNotDisturbFilter ?? current.interruptionFilter;
      final DoNotDisturbState updated = await _doNotDisturb.setEnabled(
        !current.enabled,
      );
      state = state.copyWith(
        doNotDisturbActive: updated.enabled,
        doNotDisturbAccessGranted: updated.accessGranted,
      );
      return updated;
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: DND toggle failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  Future<void> openDoNotDisturbSettings() async {
    if (!_supportsDoNotDisturb) {
      return;
    }
    await _doNotDisturb.openSettings();
  }

  /// Pause the current session.
  ///
  /// Pauses the session timer and white noise playback.
  Future<void> pause() async {
    final session = state.active;
    if (session == null || state.isPaused || session.isPaused) {
      return;
    }

    // Calculate remaining time at pause
    final remainingTime = session.remaining;

    // Update session with pause info
    final pausedSession = session.copyWith(
      pausedAt: DateTime.now(),
      pausedRemaining: remainingTime,
    );

    // Save to store
    await _store.save(pausedSession);

    // Update state
    state = state.copyWith(active: pausedSession, isPaused: true);
    _cancelExpirationTimer();

    // Pause white noise if playing
    try {
      await _whiteNoise.pauseForSession();
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: white noise pause failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    debugPrint('Session paused with ${remainingTime.inSeconds}s remaining');
  }

  /// Resume the current session.
  ///
  /// Resumes the session timer and white noise playback.
  Future<void> resume() async {
    final session = state.active;
    if (session == null || !state.isPaused || !session.isPaused) {
      return;
    }

    // Calculate new startedAt so timer resumes from paused point
    final pausedRemaining = session.pausedRemaining ?? Duration.zero;
    final newStartedAt = DateTime.now().subtract(
      session.duration - pausedRemaining,
    );

    // Update session to resume
    // NOTE: We construct a new session instead of using copyWith because
    // copyWith can't set nullable fields to null due to ?? operator
    final resumedSession = ActiveModeSession(
      modeId: session.modeId,
      startedAt: newStartedAt,
      duration: session.duration,
      strictMode: session.strictMode,
      doNotDisturbFilter: session.doNotDisturbFilter,
      pausedAt: null, // Clear pause state
      pausedRemaining: null, // Clear pause state
    );

    // Save to store
    await _store.save(resumedSession);

    // Update state
    state = state.copyWith(active: resumedSession, isPaused: false);

    // Resume white noise if it was paused by the session
    try {
      await _whiteNoise.resumeFromSessionPause();
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: white noise resume failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    // Reschedule expiration timer
    _scheduleExpiration(resumedSession);

    debugPrint('Session resumed with ${pausedRemaining.inSeconds}s remaining');
  }

  /// Toggle pause state of the current session.
  Future<void> togglePause() async {
    if (state.isPaused) {
      await resume();
    } else {
      await pause();
    }
  }

  /// Mutes/unmutes the active audio source (white noise or external music).
  Future<void> toggleSessionAudio() async {
    final mode = state.mode;
    if (mode == null) {
      return;
    }
    if (mode.whiteNoise) {
      await _whiteNoise.togglePlayback();
      return;
    }
    if (mode.externalMusicSource == null) {
      return;
    }
    final bool currentlyPaused = state.externalAudioPaused;
    try {
      final bool succeeded = currentlyPaused
          ? await _mediaController.resumeAllMedia()
          : await _mediaController.pauseAllMedia();
      if (succeeded) {
        state = state.copyWith(externalAudioPaused: !currentlyPaused);
      }
    } catch (error, stackTrace) {
      debugPrint('ModeSessionController: external audio toggle failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Toggle white noise on/off for the current session.
  ///
  /// Updates the mode settings and starts/stops white noise playback.
  Future<void> toggleWhiteNoise() async {
    final mode = state.mode;
    if (mode == null) {
      return;
    }

    final newWhiteNoiseState = !(mode.whiteNoise);

    // Update mode in repository
    final updatedMode = mode.copyWith(whiteNoise: newWhiteNoiseState);
    await ModesRepository.instance.upsert(updatedMode);

    // Update state
    state = state.copyWith(mode: updatedMode);

    // Start or stop white noise playback
    if (newWhiteNoiseState) {
      // Start white noise playback
      await _whiteNoise.togglePlayback();
    } else {
      // Stop white noise playback
      final playbackState = ref.read(whiteNoisePlaybackControllerProvider);
      if (playbackState.isPlaying) {
        await _whiteNoise.togglePlayback();
      }
    }

    debugPrint('White noise toggled to: $newWhiteNoiseState');
  }

  Future<void> updateAudioSettings({
    bool? whiteNoise,
    AlarmSound? whiteNoiseSound,
    double? whiteNoiseVolume,
    bool clearWhiteNoiseSound = false,
    AlarmSound? externalMusicSource,
    bool clearExternalMusicSource = false,
  }) async {
    final Mode? mode = state.mode;
    if (mode == null) {
      return;
    }
    final Mode updatedMode = mode.copyWith(
      whiteNoise: whiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      clearWhiteNoiseSound: clearWhiteNoiseSound,
      externalMusicSource: externalMusicSource,
      clearExternalMusicSource: clearExternalMusicSource,
    );
    await ModesRepository.instance.upsert(updatedMode);
    state = state.copyWith(mode: updatedMode, externalAudioPaused: false);
    await _syncWhiteNoise(updatedMode);
  }
}
