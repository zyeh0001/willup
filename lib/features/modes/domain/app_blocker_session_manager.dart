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
  AppBlockerSettings? _activeSettings;

  Stream<BlockAttemptLog> get events => _eventsController.stream;

  Future<PermissionSnapshot> startSession({
    required String modeId,
    required AppBlockerSettings settings,
    required bool strictMode,
    String? modeName,
  }) async {
    _ensureListening();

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

  Future<void> stopSession(
    String modeId, {
    bool notifyNative = true,
  }) async {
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
    } else if (notifyNative) {
      await _channel.stopSession(modeId);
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
  }

  void _ensureListening() {
    _blockSubscription ??= _channel.blockEvents().listen(
      _handleBlockEvent,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('AppBlockerSessionManager: block event stream error $error');
        debugPrintStack(stackTrace: stackTrace);
      },
    );
  }

  Future<void> _handleBlockEvent(BlockAttemptLog event) async {
    await _store.appendLog(event.modeId, event);
    _eventsController.add(event);
  }
}
