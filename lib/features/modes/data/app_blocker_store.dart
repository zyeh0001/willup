import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:willup/core/security/encryption_service.dart';

import '../domain/app_blocker_settings.dart';
import '../domain/block_attempt_log.dart';
import '../domain/blocked_target.dart';
import '../domain/installed_app.dart';
import '../domain/permission_snapshot.dart';

class AppBlockerStore {
  AppBlockerStore._();

  static final AppBlockerStore instance = AppBlockerStore._();

  static const String _settingsBoxName = 'app_blocker_settings_encrypted';
  static const String _logsBoxName = 'app_blocker_logs_encrypted';
  static const String _appsBoxName = 'app_blocker_apps_encrypted';
  static const String _metadataKey = '__metadata__';

  Box<String>? _settingsBox;
  Box<String>? _logsBox;
  Box<String>? _appsBox;
  final List<void Function(BlockAttemptLog)> _analyticsListeners =
      <void Function(BlockAttemptLog)>[];

  VoidCallback registerAnalyticsListener(
    void Function(BlockAttemptLog) listener,
  ) {
    _analyticsListeners.add(listener);
    return () {
      _analyticsListeners.remove(listener);
    };
  }

  Future<void> init() async {
    if (_settingsBox != null && _logsBox != null) {
      if (_appsBox != null) {
        return;
      }
    }

    _settingsBox = await _openBox(_settingsBoxName);
    _logsBox = await _openBox(_logsBoxName);
    _appsBox = await _openBox(_appsBoxName);
  }

  Future<Box<String>> _openBox(String name) async {
    try {
      return await EncryptionService.instance.openEncryptedBox<String>(name);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('AppBlockerStore: error opening $name - recreating. $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      await Hive.deleteBoxFromDisk(name);
      return EncryptionService.instance.openEncryptedBox<String>(name);
    }
  }

  Future<AppBlockerSettings> loadSettings(String modeId) async {
    await init();
    final jsonString = _settingsBox!.get(modeId);
    if (jsonString == null) {
      return AppBlockerSettings.disabled();
    }

    final Map<String, dynamic> jsonMap =
        jsonDecode(jsonString) as Map<String, dynamic>;
    return AppBlockerSettings.fromJson(jsonMap);
  }

  Future<void> saveSettings(String modeId, AppBlockerSettings settings) async {
    await init();
    final updatedSettings = settings.copyWith(lastSavedAt: DateTime.now());
    final jsonString = jsonEncode(updatedSettings.toJson());
    await _settingsBox!.put(modeId, jsonString);
  }

  Future<void> deleteSettings(String modeId) async {
    await init();
    await _settingsBox!.delete(modeId);
    await _logsBox!.delete(modeId);
  }

  Future<void> cacheInstalledApps(List<InstalledApp> apps) async {
    await init();
    final Iterable<dynamic> keysToRemove = _appsBox!.keys.where(
      (dynamic key) => key != _metadataKey,
    );
    if (keysToRemove.isNotEmpty) {
      await _appsBox!.deleteAll(keysToRemove);
    }
    for (final InstalledApp app in apps) {
      await _appsBox!.put(app.packageName, jsonEncode(app.toJson()));
    }
    await _saveMetadata({
      ..._loadMetadata(),
      'cachedAppsAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> upsertInstalledApp(InstalledApp app) async {
    await init();
    await _appsBox!.put(app.packageName, jsonEncode(app.toJson()));
  }

  Future<void> removeInstalledApp(String packageName) async {
    await init();
    await _appsBox!.delete(packageName);
  }

  Future<List<InstalledApp>> loadCachedInstalledApps() async {
    await init();
    if (_appsBox!.isEmpty) {
      return <InstalledApp>[];
    }
    final List<InstalledApp> apps = <InstalledApp>[];
    for (final MapEntry<dynamic, String> entry in _appsBox!.toMap().entries) {
      if (entry.key == _metadataKey) {
        continue;
      }
      apps.add(
        InstalledApp.fromJson(jsonDecode(entry.value) as Map<String, dynamic>),
      );
    }
    return apps;
  }

  Future<bool> isPermissionsOnboarded() async {
    await init();
    final Map<String, dynamic> data = _loadMetadata();
    return data['permissionsOnboarded'] as bool? ?? false;
  }

  Future<void> setPermissionsOnboarded(bool onboarded) async {
    await init();
    final Map<String, dynamic> data = <String, dynamic>{
      ..._loadMetadata(),
      'permissionsOnboarded': onboarded,
      'timestamp': DateTime.now().toIso8601String(),
    };
    await _saveMetadata(data);
  }

  Future<DateTime?> lastCachedAppsAt() async {
    await init();
    final Map<String, dynamic> data = _loadMetadata();
    final String? cachedAt = data['cachedAppsAt'] as String?;
    return cachedAt == null ? null : DateTime.tryParse(cachedAt);
  }

  Future<List<BlockAttemptLog>> loadLogs(String modeId) async {
    await init();
    final jsonString = _logsBox!.get(modeId);
    if (jsonString == null) {
      return <BlockAttemptLog>[];
    }

    final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
    return jsonList
        .map(
          (dynamic item) =>
              BlockAttemptLog.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> appendLog(String modeId, BlockAttemptLog log) async {
    final logs = await loadLogs(modeId);
    logs.add(log);

    const int maxEntries = 200;
    if (logs.length > maxEntries) {
      logs.removeRange(0, logs.length - maxEntries);
    }

    await _saveLogs(modeId, logs);
    for (final listener in _analyticsListeners) {
      listener(log);
    }
  }

  Future<void> replaceLogs(String modeId, List<BlockAttemptLog> logs) async {
    const int maxEntries = 200;
    final trimmedLogs = logs.length > maxEntries
        ? logs.sublist(logs.length - maxEntries)
        : logs;
    await _saveLogs(modeId, trimmedLogs);
  }

  Future<void> clearLogs(String modeId) async {
    await init();
    await _logsBox!.delete(modeId);
  }

  Future<void> dispose() async {
    await _settingsBox?.close();
    await _logsBox?.close();
    await _appsBox?.close();
    _settingsBox = null;
    _logsBox = null;
    _appsBox = null;
  }

  Future<void> _saveLogs(String modeId, List<BlockAttemptLog> logs) async {
    await init();
    final jsonString = jsonEncode(
      logs.map((BlockAttemptLog log) => log.toJson()).toList(growable: false),
    );
    await _logsBox!.put(modeId, jsonString);
  }

  AppBlockerSettings migrateLegacySettings({
    required bool enabled,
    required List<String> blockedPackages,
  }) {
    final List<BlockedTarget> targets = blockedPackages
        .map(
          (String package) => BlockedTarget(
            id: package,
            type: BlockedTargetType.app,
            label: package,
            addedByUser: true,
          ),
        )
        .toList();

    return AppBlockerSettings(
      enabled: enabled && targets.isNotEmpty,
      blockedTargets: targets,
      permissionState: PermissionSnapshot.initial(),
    );
  }

  Map<String, dynamic> _loadMetadata() {
    final String? value = _appsBox?.get(_metadataKey);
    if (value == null) {
      return <String, dynamic>{};
    }
    try {
      return jsonDecode(value) as Map<String, dynamic>;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _saveMetadata(Map<String, dynamic> data) async {
    await _appsBox!.put(_metadataKey, jsonEncode(data));
  }
}
