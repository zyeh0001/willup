import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:willup/features/modes/data/app_blocker_store.dart';
import 'package:willup/features/modes/domain/app_blocker_session_manager.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/default_block_targets.dart';
import 'package:willup/features/modes/domain/installed_app.dart';
import 'package:willup/features/modes/domain/installed_app_event.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/core/services/app_blocker_channel.dart';

class AppBlockerControllerArgs {
  const AppBlockerControllerArgs({
    required this.modeId,
    required this.modeName,
    required this.initialSettings,
    this.sessionManager,
    this.store,
  });

  final String modeId;
  final String modeName;
  final AppBlockerSettings initialSettings;
  final AppBlockerSessionManager? sessionManager;
  final AppBlockerStore? store;
}

final appBlockerControllerProvider = NotifierProvider.autoDispose
    .family<AppBlockerController, AppBlockerState, AppBlockerControllerArgs>(
      AppBlockerController.new,
    );

class AppBlockerController extends Notifier<AppBlockerState> {
  AppBlockerController(this._args);

  final AppBlockerControllerArgs _args;
  late final AppBlockerSessionManager _sessionManager;
  late final AppBlockerStore _store;
  late String _modeId;
  late String _modeName;
  VoidCallback? _removeAnalyticsListener;
  StreamSubscription<AppInventoryEvent>? _appInventorySubscription;
  bool _bootstrapped = false;
  static const Duration _appsCacheTtl = Duration(hours: 12);

  String get modeId => _modeId;

  @override
  AppBlockerState build() {
    _modeId = _args.modeId;
    _modeName = _args.modeName;
    _sessionManager = _args.sessionManager ?? AppBlockerSessionManager();
    _store = _args.store ?? AppBlockerStore.instance;
    _removeAnalyticsListener = _store.registerAnalyticsListener(
      _handleAnalyticsEvent,
    );
    ref.onDispose(() {
      _removeAnalyticsListener?.call();
      _appInventorySubscription?.cancel();
      unawaited(_sessionManager.dispose());
    });
    if (!_bootstrapped) {
      _bootstrapped = true;
      Future.microtask(_bootstrap);
    }
    return AppBlockerState.initial(
      modeId: modeId,
      settings: _args.initialSettings,
    );
  }

  Stream<BlockAttemptLog> get blockEvents => _sessionManager.events;

  Future<void> _loadCachedApps() async {
    try {
      final List<InstalledApp> cached = await _store.loadCachedInstalledApps();
      if (cached.isEmpty) {
        return;
      }
      if (!ref.mounted) {
        return;
      }
      _applyInstalledApps(cached);
    } catch (error, stackTrace) {
      debugPrint('AppBlockerController: failed to load cached apps $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _refreshInstalledApps() async {
    try {
      state = state.copyWith(appsLoading: true);
      final List<InstalledApp> apps = await _sessionManager.fetchInstalledApps(
        includeSystemApps: true,
      );
      if (!ref.mounted) {
        await _store.cacheInstalledApps(apps);
        return;
      }
      await _store.cacheInstalledApps(apps);
      _applyInstalledApps(apps);
    } catch (error, stackTrace) {
      debugPrint('AppBlockerController: failed to refresh apps $error');
      debugPrintStack(stackTrace: stackTrace);
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage: state.errorMessage ?? 'Unable to load installed apps',
        );
      }
    } finally {
      if (ref.mounted) {
        state = state.copyWith(appsLoading: false);
      }
    }
  }

  void _listenForAppInventory() {
    _appInventorySubscription ??= _sessionManager.appInventoryEvents().listen(
      _handleAppInventoryEvent,
    );
  }

  Future<void> _handleAppInventoryEvent(AppInventoryEvent event) async {
    if (!ref.mounted) {
      return;
    }
    final List<InstalledApp> current = List<InstalledApp>.from(
      state.installedApps,
    );
    switch (event.type) {
      case AppInventoryEventType.removed:
        current.removeWhere(
          (InstalledApp app) => app.packageName == event.packageName,
        );
        await _store.removeInstalledApp(event.packageName);
        break;
      case AppInventoryEventType.added:
      case AppInventoryEventType.updated:
        final InstalledApp? app = event.app;
        if (app == null) {
          return;
        }
        final int index = current.indexWhere(
          (InstalledApp existing) => existing.packageName == app.packageName,
        );
        if (index >= 0) {
          current[index] = app;
        } else {
          current.add(app);
        }
        await _store.upsertInstalledApp(app);
        break;
    }
    _applyInstalledApps(current);
  }

  void _applyInstalledApps(List<InstalledApp> apps) {
    if (!ref.mounted) {
      return;
    }
    final List<InstalledApp> sorted = _sortInstalledApps(apps);
    state = state.copyWith(
      installedApps: sorted,
      availableApps: _buildAvailableAppTargets(sorted),
    );
  }

  List<InstalledApp> _sortInstalledApps(List<InstalledApp> apps) {
    final List<InstalledApp> userApps = apps
        .where((app) => !app.isSystemApp)
        .toList();
    final List<InstalledApp> systemApps = apps
        .where((app) => app.isSystemApp)
        .toList();
    userApps.sort(
      (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    systemApps.sort(
      (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return <InstalledApp>[...userApps, ...systemApps];
  }

  List<BlockedTarget> _buildAvailableAppTargets(List<InstalledApp> apps) {
    final Map<String, BlockedTarget> merged = <String, BlockedTarget>{};

    for (final InstalledApp app in apps) {
      merged[app.packageName] = _installedAppToTarget(app);
    }

    for (final BlockedTarget target in state.selectedApps) {
      merged.putIfAbsent(target.id, () => target);
    }

    return merged.values.toList();
  }

  BlockedTarget _installedAppToTarget(InstalledApp app) {
    return BlockedTarget(
      id: app.packageName,
      type: BlockedTargetType.app,
      label: app.label,
      icon: app.iconBase64,
      addedByUser: false,
    );
  }

  Future<void> _bootstrap() async {
    await Future.wait(<Future<void>>[_loadFromStore(), _loadCachedApps()]);
    if (!ref.mounted) {
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime? cachedAt = await _store.lastCachedAppsAt();
    final bool hasCachedList = state.installedApps.isNotEmpty;
    final bool cacheFresh =
        cachedAt != null && now.difference(cachedAt) < _appsCacheTtl;
    if (!hasCachedList || !cacheFresh) {
      unawaited(_refreshInstalledApps());
    } else {
      // Cache is fresh, no need to refresh - clear loading state
      state = state.copyWith(appsLoading: false);
    }
    _listenForAppInventory();
  }

  Future<void> _loadFromStore() async {
    try {
      state = state.copyWith(isLoading: true, errorMessage: null);
      final stored = await _store.loadSettings(modeId);
      if (!ref.mounted) {
        return;
      }
      final AppBlockerSettings resolved = _shouldUseStoredSettings(stored)
          ? stored
          : state.settings;
      state = state.copyWith(
        settings: resolved,
        isLoading: false,
        dirty: false,
        availableWebsites: _mergeWebsiteOptions(
          resolved.blockedTargets,
          extras: state.availableWebsites,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('AppBlockerController: failed to load settings $error');
      debugPrintStack(stackTrace: stackTrace);
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Unable to load App Blocker settings',
        );
      }
    }
  }

  bool _shouldUseStoredSettings(AppBlockerSettings stored) {
    if (stored.enabled) {
      return true;
    }
    if (stored.blockedTargets.isNotEmpty) {
      return true;
    }
    return false;
  }

  void setAvailableApps(List<BlockedTarget> apps) {
    state = state.copyWith(availableApps: apps);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleEnabled(bool enabled) {
    final updated = state.settings.copyWith(enabled: enabled);
    _updateSettings(updated);
    _logTelemetry('app_blocker_toggle', {
      'modeId': modeId,
      'enabled': enabled,
      'missingPermissions': state.missingPermissions,
    });
  }

  void setTargetSelected(BlockedTarget target, bool selected) {
    final List<BlockedTarget> existing = state.settings.blockedTargets;
    if (selected) {
      final List<BlockedTarget> updated = <BlockedTarget>[...existing];
      final index = updated.indexWhere((item) => item.id == target.id);
      if (index >= 0) {
        updated[index] = target;
      } else {
        updated.add(target);
      }
      _updateSettings(
        state.settings.copyWith(
          blockedTargets: updated,
          enabled: true,
        ),
      );
    } else {
      _updateSettings(
        state.settings.copyWith(
          blockedTargets: existing
              .where((item) => item.id != target.id)
              .toList(),
        ),
      );
    }
  }

  void replaceTargets(List<BlockedTarget> targets) {
    _updateSettings(
      state.settings.copyWith(
        blockedTargets: targets,
        enabled: targets.isNotEmpty ? true : state.settings.enabled,
      ),
    );
  }

  void removeTarget(String targetId) {
    setTargetSelected(
      BlockedTarget(
        id: targetId,
        type: BlockedTargetType.website,
        label: targetId,
      ),
      false,
    );
  }

  void addWebsite(String domain, {String? label, bool select = true}) {
    final String normalized = domain.trim().toLowerCase();
    if (normalized.isEmpty) {
      return;
    }

    final BlockedTarget target = BlockedTarget(
      id: normalized,
      type: BlockedTargetType.website,
      label: (label ?? domain).trim().isEmpty ? normalized : label!.trim(),
      addedByUser: true,
      createdAt: DateTime.now(),
    );
    final List<BlockedTarget> available = <BlockedTarget>[
      ...state.availableWebsites.where((item) => item.id != target.id),
      target,
    ];
    state = state.copyWith(
      availableWebsites: _mergeWebsiteOptions(
        state.settings.blockedTargets,
        extras: available,
      ),
      dirty: true,
    );
    if (select) {
      setTargetSelected(target, true);
    }
  }

  Future<void> save() async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      await _sessionManager.updateTargets(
        modeId: modeId,
        settings: state.settings,
      );
      state = state.copyWith(isSaving: false, dirty: false);
      _logTelemetry('app_blocker_save', {
        'modeId': modeId,
        'enabled': state.settings.enabled,
        'apps': state.selectedApps.length,
        'websites': state.selectedWebsites.length,
      });
    } catch (error, stackTrace) {
      debugPrint('AppBlockerController: save failed $error');
      debugPrintStack(stackTrace: stackTrace);
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to save App Blocker changes',
      );
      _logTelemetry('app_blocker_save_error', {
        'modeId': modeId,
        'message': error.toString(),
      });
    }
  }

  Future<PermissionRequestResult> requestPermissions(
    List<String> permissions,
  ) async {
    state = state.copyWith(permissionInProgress: true, errorMessage: null);
    try {
      final result = await _sessionManager.requestPermissions(permissions);
      await _applyPermissionSnapshot(result.snapshot);
      _logTelemetry('app_blocker_permission', {
        'modeId': modeId,
        'granted': result.snapshot.allGranted,
        'missing': state.missingPermissions,
      });
      return result;
    } catch (error, stackTrace) {
      debugPrint('AppBlockerController: permission flow failed $error');
      debugPrintStack(stackTrace: stackTrace);
      state = state.copyWith(
        permissionInProgress: false,
        errorMessage: 'Permission request failed',
      );
      _logTelemetry('app_blocker_permission_error', {
        'modeId': modeId,
        'message': error.toString(),
      });
      rethrow;
    }
  }

  Future<void> refreshPermissionSnapshot() async {
    try {
      final snapshot = await _sessionManager.checkPermissions();
      await _applyPermissionSnapshot(snapshot);
    } catch (error, stackTrace) {
      debugPrint('AppBlockerController: refresh permissions failed $error');
      debugPrintStack(stackTrace: stackTrace);
      state = state.copyWith(
        permissionInProgress: false,
        errorMessage: state.errorMessage ?? 'Unable to refresh permissions',
      );
    }
  }

  Future<PermissionSnapshot> startSession({required bool strictMode}) async {
    final snapshot = await _sessionManager.startSession(
      modeId: modeId,
      settings: state.settings,
      strictMode: strictMode,
      modeName: _modeName,
    );
    final updatedSettings = state.settings.copyWith(permissionState: snapshot);
    await _store.saveSettings(modeId, updatedSettings);
    state = state.copyWith(settings: updatedSettings);
    return snapshot;
  }

  Future<void> stopSession() {
    return _sessionManager.stopSession(modeId);
  }

  Future<List<BlockAttemptLog>> loadLogs() {
    return _sessionManager.loadLogs(modeId);
  }

  Future<void> clearLogs() {
    return _sessionManager.clearLogs(modeId);
  }

  void markClean() {
    state = state.copyWith(dirty: false);
  }

  void _updateSettings(AppBlockerSettings updated) {
    state = state.copyWith(
      settings: updated,
      dirty: true,
      availableWebsites: _mergeWebsiteOptions(
        updated.blockedTargets,
        extras: state.availableWebsites,
      ),
      missingPermissions: _missingFromSnapshot(updated.permissionState),
      errorMessage: null,
    );
  }

  List<BlockedTarget> _mergeWebsiteOptions(
    List<BlockedTarget> selected, {
    List<BlockedTarget>? extras,
  }) {
    final Map<String, BlockedTarget> merged = {
      for (final target in defaultWebsiteTargets()) target.id: target,
    };
    if (extras != null) {
      for (final BlockedTarget target in extras) {
        if (target.type == BlockedTargetType.website) {
          merged[target.id] = target;
        }
      }
    }
    for (final target in selected) {
      if (target.type == BlockedTargetType.website) {
        merged[target.id] = target;
      }
    }
    final List<BlockedTarget> sorted = merged.values.toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return sorted;
  }

  void _handleAnalyticsEvent(BlockAttemptLog log) {
    if (log.modeId != modeId) {
      return;
    }
    _logTelemetry('app_blocker_block_event', {
      'modeId': modeId,
      'targetId': log.targetId,
      'targetType': log.targetType.name,
      'surface': log.surface.name,
      'timestamp': log.timestamp.toIso8601String(),
    });
  }

  void _logTelemetry(String event, Map<String, Object?> payload) {
    debugPrint('[AppBlockerTelemetry] $event -> $payload');
  }

  Future<void> _applyPermissionSnapshot(PermissionSnapshot snapshot) async {
    final updatedSettings = state.settings.copyWith(permissionState: snapshot);
    await _store.saveSettings(modeId, updatedSettings);
    if (!ref.mounted) {
      return;
    }
    state = state.copyWith(
      permissionInProgress: false,
      settings: updatedSettings,
      missingPermissions: _missingFromSnapshot(snapshot),
      errorMessage: null,
    );
  }

  List<String> _missingFromSnapshot(PermissionSnapshot snapshot) {
    final missing = <String>[];
    if (!snapshot.usageAccessGranted) {
      missing.add('usage');
    }
    if (!snapshot.notificationListenerGranted) {
      missing.add('notification');
    }
    if (!snapshot.accessibilityGranted) {
      missing.add('accessibility');
    }
    return missing;
  }
}

class AppBlockerState {
  const AppBlockerState({
    required this.modeId,
    required this.settings,
    required this.availableApps,
    required this.availableWebsites,
    required this.installedApps,
    required this.missingPermissions,
    required this.searchQuery,
    required this.isLoading,
    required this.isSaving,
    required this.permissionInProgress,
    required this.appsLoading,
    required this.dirty,
    this.errorMessage,
  });

  factory AppBlockerState.initial({
    required String modeId,
    required AppBlockerSettings settings,
  }) {
    return AppBlockerState(
      modeId: modeId,
      settings: settings,
      availableApps: const <BlockedTarget>[],
      availableWebsites: defaultWebsiteTargets(),
      installedApps: const <InstalledApp>[],
      missingPermissions: const <String>[],
      searchQuery: '',
      isLoading: true,
      isSaving: false,
      permissionInProgress: false,
      appsLoading: true,
      dirty: false,
    );
  }

  static const Object _unset = Object();

  final String modeId;
  final AppBlockerSettings settings;
  final List<BlockedTarget> availableApps;
  final List<BlockedTarget> availableWebsites;
  final List<InstalledApp> installedApps;
  final List<String> missingPermissions;
  final String searchQuery;
  final bool isLoading;
  final bool isSaving;
  final bool permissionInProgress;
  final bool appsLoading;
  final bool dirty;
  final String? errorMessage;

  bool get isEnabled => settings.enabled;

  List<BlockedTarget> get selectedApps => settings.blockedTargets
      .where((target) => target.type == BlockedTargetType.app)
      .toList();

  List<BlockedTarget> get selectedWebsites => settings.blockedTargets
      .where((target) => target.type == BlockedTargetType.website)
      .toList();

  AppBlockerState copyWith({
    AppBlockerSettings? settings,
    List<BlockedTarget>? availableApps,
    List<BlockedTarget>? availableWebsites,
    List<InstalledApp>? installedApps,
    List<String>? missingPermissions,
    String? searchQuery,
    bool? isLoading,
    bool? isSaving,
    bool? permissionInProgress,
    bool? appsLoading,
    bool? dirty,
    Object? errorMessage = _unset,
  }) {
    return AppBlockerState(
      modeId: modeId,
      settings: settings ?? this.settings,
      availableApps: availableApps ?? this.availableApps,
      availableWebsites: availableWebsites ?? this.availableWebsites,
      installedApps: installedApps ?? this.installedApps,
      missingPermissions: missingPermissions ?? this.missingPermissions,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      permissionInProgress: permissionInProgress ?? this.permissionInProgress,
      appsLoading: appsLoading ?? this.appsLoading,
      dirty: dirty ?? this.dirty,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
