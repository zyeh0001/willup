import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/services/next_trigger_calculator.dart';

/// Repository for managing alarm persistence and state
class AlarmRepository {
  static final AlarmRepository instance = AlarmRepository._internal();
  AlarmRepository._internal();

  static const String _boxName = 'alarms';
  Box<String>? _box;

  /// Notifies listeners when alarms change
  final ValueNotifier<List<Alarm>> alarmsNotifier = ValueNotifier([]);

  /// Initialize the repository and load alarms from storage
  Future<void> init() async {
    // Try to open with new String type
    try {
      _box = await Hive.openBox<String>(_boxName);
    } catch (e) {
      // If opening fails (e.g., incompatible type), delete and recreate
      debugPrint('Error opening alarms box, recreating: $e');
      await Hive.deleteBoxFromDisk(_boxName);
      _box = await Hive.openBox<String>(_boxName);
    }
    await _loadAlarms();
  }

  /// Load all alarms from storage and update notifier
  Future<void> _loadAlarms() async {
    final alarms = await getAll();
    alarmsNotifier.value = alarms;
  }

  /// Get all alarms sorted by alarm time (earliest first)
  Future<List<Alarm>> getAll() async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    final alarms = <Alarm>[];

    for (final key in _box!.keys) {
      try {
        final jsonString = _box!.get(key);
        if (jsonString == null) continue;

        final json = jsonDecode(jsonString) as Map<String, dynamic>;
        final alarm = Alarm.fromJson(json);
        alarms.add(alarm);
      } catch (e) {
        debugPrint('Error loading alarm $key: $e');
      }
    }

    // Sort primarily by next trigger (soonest first), then by scheduled time
    alarms.sort((a, b) {
      final aTrigger = a.nextTriggerAtLocal;
      final bTrigger = b.nextTriggerAtLocal;

      if (aTrigger != null && bTrigger != null) {
        final diff = aTrigger.compareTo(bTrigger);
        if (diff != 0) return diff;
      } else if (aTrigger != null) {
        return -1;
      } else if (bTrigger != null) {
        return 1;
      }

      final aMinutes = a.timeLocal.hour * 60 + a.timeLocal.minute;
      final bMinutes = b.timeLocal.hour * 60 + b.timeLocal.minute;
      return aMinutes.compareTo(bMinutes);
    });

    return alarms;
  }

  /// Get a single alarm by ID
  Future<Alarm?> getById(String id) async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    try {
      final jsonString = _box!.get(id);
      if (jsonString == null) return null;

      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return Alarm.fromJson(json);
    } catch (e) {
      debugPrint('Error loading alarm $id: $e');
      return null;
    }
  }

  /// Save or update an alarm
  /// Recalculates next trigger time and notifies listeners
  Future<void> upsert(Alarm alarm) async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    // Calculate next trigger time
    final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

    // Update alarm with new trigger time and timestamps
    final now = DateTime.now();
    final updatedAlarm = alarm.copyWith(
      nextTriggerAtLocal: nextTrigger,
      updatedAt: now,
      createdAt: alarm.createdAt ?? now,
    );

    // Save to Hive as JSON string
    final jsonString = jsonEncode(updatedAlarm.toJson());
    await _box!.put(updatedAlarm.id, jsonString);

    // Reload and notify
    await _loadAlarms();
  }

  /// Delete an alarm by ID
  Future<void> delete(String id) async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    await _box!.delete(id);
    await _loadAlarms();
  }

  /// Soft delete an alarm (sets deletedAt timestamp)
  Future<void> softDelete(String id) async {
    final alarm = await getById(id);
    if (alarm == null) return;

    final deletedAlarm = alarm.copyWith(
      deletedAt: DateTime.now(),
      enabled: false,
    );

    final jsonString = jsonEncode(deletedAlarm.toJson());
    await _box!.put(id, jsonString);
    await _loadAlarms();
  }

  /// Update only the enabled state of an alarm
  /// Preserves nextTriggerAtLocal to maintain sort order
  Future<void> setEnabled(String id, bool enabled) async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    final alarm = await getById(id);
    if (alarm == null) return;

    // Preserve the nextTriggerAtLocal so alarm stays in same position
    final updatedAlarm = alarm.copyWith(
      enabled: enabled,
      updatedAt: DateTime.now(),
    );

    // Save directly without recalculating nextTriggerAtLocal
    final jsonString = jsonEncode(updatedAlarm.toJson());
    await _box!.put(updatedAlarm.id, jsonString);

    // Reload and notify
    await _loadAlarms();
  }

  /// Update alarm without recalculating nextTriggerAtLocal
  /// Used for snooze tracking to preserve the current trigger time
  Future<void> updateWithoutRecalculation(Alarm alarm) async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    final now = DateTime.now();
    final updatedAlarm = alarm.copyWith(
      updatedAt: now,
      createdAt: alarm.createdAt ?? now,
    );

    // Save directly without recalculating nextTriggerAtLocal
    final jsonString = jsonEncode(updatedAlarm.toJson());
    await _box!.put(updatedAlarm.id, jsonString);

    // Reload and notify
    await _loadAlarms();
  }

  /// Clear all alarms (useful for testing)
  Future<void> clear() async {
    if (_box == null) {
      throw StateError('AlarmRepository not initialized. Call init() first.');
    }

    await _box!.clear();
    await _loadAlarms();
  }

  /// Dispose resources
  void dispose() {
    alarmsNotifier.dispose();
  }
}
