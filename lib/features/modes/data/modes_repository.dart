import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/modes/data/app_blocker_store.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_schedule_coordinator.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';

class ModesRepository {
  ModesRepository._();

  static final ModesRepository _instance = ModesRepository._();

  static ModesRepository get instance => _instance;

  static const _storageKey = 'modes_v1';

  final ValueNotifier<List<Mode>> modes = ValueNotifier<List<Mode>>(<Mode>[]);

  bool _initialized = false;
  SharedPreferences? _prefs;
  final AppBlockerStore _appBlockerStore = AppBlockerStore.instance;

  Future<void> init() async {
    if (_initialized) {
      return;
    }
    await _appBlockerStore.init();
    _prefs = await SharedPreferences.getInstance();
    await _load();
    _initialized = true;
  }

  Future<void> _load() async {
    final stored = _prefs?.getStringList(_storageKey);
    if (stored == null || stored.isEmpty) {
      await seedDefaultsIfEmpty();
      return;
    }

    final values = stored
        .map(
          (encoded) =>
              Mode.fromJson(json.decode(encoded) as Map<String, dynamic>),
        )
        .toList();
    if (values.isEmpty) {
      await seedDefaultsIfEmpty();
    } else {
      final hydrated = <Mode>[];
      for (final mode in values) {
        hydrated.add(await _hydrateAppBlocker(mode));
      }
      modes.value = hydrated;
      await _syncSchedulesForModes(hydrated);
    }
  }

  Future<void> seedDefaultsIfEmpty() async {
    final defaults = <Mode>[createPreSleepMode(), createFocusMode()];
    modes.value = defaults;
    await Future.wait(
      defaults.map(
        (mode) => _appBlockerStore.saveSettings(mode.id, mode.appBlocker),
      ),
    );
    await _persist();
    await _syncSchedulesForModes(defaults);
  }

  Future<List<Mode>> getAll() async {
    await init();
    return modes.value;
  }

  Mode? getById(String id) {
    for (final mode in modes.value) {
      if (mode.id == id) {
        return mode;
      }
    }
    return null;
  }

  Future<Mode> upsert(Mode mode) async {
    await init();
    final updated = List<Mode>.from(modes.value);
    final index = updated.indexWhere((item) => item.id == mode.id);
    final now = DateTime.now();
    if (index >= 0) {
      final existing = updated[index];
      updated[index] = mode.copyWith(
        createdAt: existing.createdAt,
        updatedAt: now,
      );
    } else {
      updated.add(
        mode.copyWith(updatedAt: now, createdAt: mode.createdAt ?? now),
      );
    }
    updated.sort((a, b) {
      if (a.isBuiltIn != b.isBuiltIn) {
        return a.isBuiltIn ? -1 : 1;
      }
      if (a.isBuiltIn && b.isBuiltIn) {
        final priority = {
          ModeType.preSleep: 0,
          ModeType.focus: 1,
          ModeType.custom: 2,
        };
        return priority[a.type]!.compareTo(priority[b.type]!);
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    modes.value = updated;
    await _appBlockerStore.saveSettings(mode.id, mode.appBlocker);
    await _persist();
    await ModeScheduleCoordinator.instance.syncMode(mode);
    return mode;
  }

  Future<void> delete(String id) async {
    await init();
    final updated = List<Mode>.from(modes.value);
    final index = updated.indexWhere((mode) => mode.id == id);
    if (index < 0) {
      return;
    }
    if (updated[index].isBuiltIn) {
      throw StateError('Cannot delete built-in mode');
    }
    final removed = updated.removeAt(index);
    modes.value = updated;
    await _appBlockerStore.deleteSettings(removed.id);
    await _persist();
    await ModeScheduleCoordinator.instance.cancel(removed.id);
  }

  Future<void> _persist() async {
    final encoded = modes.value
        .map((mode) => json.encode(mode.toJson()))
        .toList();
    await _prefs?.setStringList(_storageKey, encoded);
  }

  Future<Mode> _hydrateAppBlocker(Mode mode) async {
    try {
      final settings = await _appBlockerStore.loadSettings(mode.id);
      if (settings.enabled || settings.blockedTargets.isNotEmpty) {
        return mode.copyWith(appBlocker: settings);
      }

      // Persist initial state for future lookups
      await _appBlockerStore.saveSettings(mode.id, mode.appBlocker);
      return mode;
    } catch (error, stackTrace) {
      debugPrint('Failed to hydrate AppBlocker for mode ${mode.id}: $error');
      debugPrintStack(stackTrace: stackTrace);
      return mode;
    }
  }

  Future<void> _syncSchedulesForModes(List<Mode> entries) async {
    for (final mode in entries) {
      await ModeScheduleCoordinator.instance.syncMode(mode);
    }
  }
}
