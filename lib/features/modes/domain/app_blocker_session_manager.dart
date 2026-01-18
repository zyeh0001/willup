import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:willup/core/services/app_blocker_channel.dart';
import 'package:willup/features/modes/data/app_blocker_store.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/installed_app.dart';
import 'package:willup/features/modes/domain/installed_app_event.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';

class AppBlockerSessionManager {
  AppBlockerSessionManager({AppBlockerChannel? channel, AppBlockerStore? store})
    : _channel = channel ?? AppBlockerChannel(),
      _store = store ?? AppBlockerStore.instance;

  final AppBlockerChannel _channel;
  final AppBlockerStore _store;

  final StreamController<BlockAttemptLog> _eventsController =
      StreamController<BlockAttemptLog>.broadcast();

  StreamSubscription<BlockAttemptLog>? _blockSubscription;
  String? _activeModeId;
  String? _foregroundNotificationModeId;
  AppBlockerSettings? _activeSettings;
  int _streamRetryCount = 0;
  static const int _maxRetries = 5;

  Stream<BlockAttemptLog> get events => _eventsController.stream;

  Future<PermissionSnapshot> startSession({
    required String modeId,
    required AppBlockerSettings settings,
    required bool strictMode,
    String? modeName,
  }) async {
    _ensureListening();
    await hideForegroundNotification(modeId: modeId);

    final PermissionSnapshot snapshot = await _channel.initializeSession(
      modeId: modeId,
      settings: settings,
      strictMode: strictMode,
      modeName: modeName,
    );

    final AppBlockerSettings updatedSettings = settings.copyWith(
      permissionState: snapshot,
    );
    await _store.saveSettings(modeId, updatedSettings);

    _activeModeId = modeId;
    _activeSettings = updatedSettings;
    _foregroundNotificationModeId = null;
    return snapshot;
  }

  Future<void> updateTargets({
    required String modeId,
    required AppBlockerSettings settings,
  }) async {
    await _store.saveSettings(modeId, settings);
    if (_activeModeId == modeId) {
      _activeSettings = settings;
      await _channel.updateTargets(settings.blockedTargets);
    }
  }

  Future<void> stopSession(String modeId, {bool notifyNative = true}) async {
    if (_activeModeId == modeId) {
      if (notifyNative) {
        await _channel.stopSession(modeId);
      }
      final settings = _activeSettings;
      if (settings != null) {
        await _store.saveSettings(modeId, settings);
      }
      _activeModeId = null;
      _activeSettings = null;
      _foregroundNotificationModeId = null;
    } else if (notifyNative) {
      await _channel.stopSession(modeId);
    }
    if (notifyNative) {
      if (_foregroundNotificationModeId == modeId) {
        _foregroundNotificationModeId = null;
      }
    } else {
      await hideForegroundNotification(modeId: modeId);
    }
  }

  Future<PermissionRequestResult> requestPermissions(
    List<String> permissions,
  ) async {
    return _channel.requestPermissions(permissions);
  }

  Future<List<BlockAttemptLog>> loadLogs(String modeId) {
    return _store.loadLogs(modeId);
  }

  Future<void> clearLogs(String modeId) {
    return _store.clearLogs(modeId);
  }

  Future<void> setDebugLoggingEnabled(bool enabled) {
    return _channel.setDebugLoggingEnabled(enabled);
  }

  Future<List<InstalledApp>> fetchInstalledApps({
    bool includeSystemApps = false,
  }) {
    return _channel.listInstalledApps(includeSystemApps: includeSystemApps);
  }

  Stream<AppInventoryEvent> appInventoryEvents() {
    return _channel.appInventoryEvents();
  }

  Stream<String?> sessionStoppedEvents() {
    return _channel.sessionStoppedEvents();
  }

  Future<PermissionSnapshot> checkPermissions() {
    return _channel.checkPermissions();
  }

  Future<void> dispose() async {
    await _blockSubscription?.cancel();
    await _eventsController.close();
    await hideForegroundNotification();
  }

  Future<void> showForegroundNotification({
    required String modeId,
    String? modeName,
    bool strictMode = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    if (_foregroundNotificationModeId == modeId) {
      return;
    }
    try {
      await _channel.startForegroundNotification(
        modeId: modeId,
        modeName: modeName,
        strictMode: strictMode,
      );
      _foregroundNotificationModeId = modeId;
    } catch (error, stackTrace) {
      debugPrint(
        'AppBlockerSessionManager: failed to show foreground notification $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> hideForegroundNotification({String? modeId}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _foregroundNotificationModeId = null;
      return;
    }
    final String? target = modeId ?? _foregroundNotificationModeId;
    if (target == null) {
      return;
    }
    try {
      await _channel.stopForegroundNotification(modeId: target);
    } catch (error, stackTrace) {
      debugPrint(
        'AppBlockerSessionManager: failed to hide foreground notification $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      if (_foregroundNotificationModeId == target) {
        _foregroundNotificationModeId = null;
      }
    }
  }

  void _ensureListening() {
    if (_blockSubscription != null) return;

    _blockSubscription = _channel.blockEvents().listen(
      _handleBlockEvent,
      onError: (Object error, StackTrace stackTrace) {
        if (kDebugMode) {
          debugPrint(
            'AppBlockerSessionManager: block event stream error $error',
          );
          debugPrintStack(stackTrace: stackTrace);
        }

        // Attempt to recover with exponential backoff
        _restartStreamWithBackoff();
      },
      onDone: () {
        // Stream closed unexpectedly, try to restart
        if (_activeModeId != null) {
          _restartStreamWithBackoff();
        }
      },
    );

    // Reset retry count on successful connection
    _streamRetryCount = 0;
  }

  /// Restart the stream subscription with exponential backoff
  Future<void> _restartStreamWithBackoff() async {
    if (_streamRetryCount >= _maxRetries) {
      if (kDebugMode) {
        debugPrint(
          'AppBlockerSessionManager: max retries reached, giving up on stream',
        );
      }
      return;
    }

    // Cancel existing subscription
    await _blockSubscription?.cancel();
    _blockSubscription = null;

    // Calculate backoff delay: 100ms, 200ms, 400ms, 800ms, 1600ms
    final delayMs = 100 * (1 << _streamRetryCount);
    _streamRetryCount++;

    if (kDebugMode) {
      debugPrint(
        'AppBlockerSessionManager: retrying stream in ${delayMs}ms (attempt $_streamRetryCount/$_maxRetries)',
      );
    }

    await Future.delayed(Duration(milliseconds: delayMs));

    // Only restart if there's still an active session
    if (_activeModeId != null) {
      _ensureListening();
    }
  }

  Future<void> _handleBlockEvent(BlockAttemptLog event) async {
    await _store.appendLog(event.modeId, event);
    _eventsController.add(event);
  }
}
