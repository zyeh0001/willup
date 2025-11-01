import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/modes/data/mode_session_store.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/active_mode_session.dart';
import 'package:willup/features/modes/domain/app_blocker_session_manager.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';

class ModeSessionState {
  const ModeSessionState({
    this.active,
    this.mode,
    this.permissionSnapshot,
    this.recentBlocks = const <BlockAttemptLog>[],
    this.errorMessage,
    this.restoring = false,
  });

  static const Object _unset = Object();

  final ActiveModeSession? active;
  final Mode? mode;
  final PermissionSnapshot? permissionSnapshot;
  final List<BlockAttemptLog> recentBlocks;
  final String? errorMessage;
  final bool restoring;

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
  WhiteNoisePlaybackController get _whiteNoise =>
      ref.read(whiteNoisePlaybackControllerProvider.notifier);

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
      );
      await _store.save(session);
      state = ModeSessionState(
        active: session,
        mode: mode,
        permissionSnapshot: snapshot,
        recentBlocks: const <BlockAttemptLog>[],
        restoring: false,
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

  Future<void> stop() async {
    final ActiveModeSession? session = state.active;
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
    _cancelExpirationTimer();
    if (session != null) {
      await _sessionManager.hideForegroundNotification(modeId: session.modeId);
    }
    state = const ModeSessionState(restoring: false);
    await _stopWhiteNoise();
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
    state = state.copyWith(mode: mode);
    await _syncWhiteNoise(mode);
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
    state = state.copyWith(mode: mode);
    await _syncWhiteNoise(mode);
    if (session.isExpired) {
      await stop();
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
        await stop();
        return;
      }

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
        );
        _scheduleExpiration(saved);
      } else {
        state = ModeSessionState(
          active: saved,
          mode: mode,
          permissionSnapshot: snapshot,
          recentBlocks: await _sessionManager.loadLogs(saved.modeId),
          restoring: false,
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
    _cancelExpirationTimer();
    state = const ModeSessionState(restoring: false);
    await _stopWhiteNoise();
  }

  void _scheduleExpiration(ActiveModeSession session) {
    _cancelExpirationTimer();
    final Duration remaining = session.remaining;
    if (remaining <= Duration.zero) {
      unawaited(stop());
      return;
    }
    _expirationTimer = Timer(remaining, () async {
      if (state.active?.modeId != session.modeId) {
        return;
      }
      await stop();
    });
  }

  void _cancelExpirationTimer() {
    _expirationTimer?.cancel();
    _expirationTimer = null;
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
}
