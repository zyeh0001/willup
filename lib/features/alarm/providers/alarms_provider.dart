import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/providers/alarm_repository_provider.dart';
import 'package:willup/features/alarm/services/alarm_repository.dart';
import 'package:willup/core/services/alarm_scheduler_service.dart';

/// Notifier for managing alarm state using ValueNotifier from repository
class AlarmsNotifier extends Notifier<AsyncValue<List<Alarm>>> {
  late final AlarmRepository _repository;

  @override
  AsyncValue<List<Alarm>> build() {
    _repository = ref.watch(alarmRepositoryProvider);

    // Listen to repository changes
    _repository.alarmsNotifier.addListener(_onAlarmsChanged);

    // Clean up listener when provider is disposed
    ref.onDispose(() {
      _repository.alarmsNotifier.removeListener(_onAlarmsChanged);
    });

    // Load initial data
    _loadAlarms();

    return const AsyncValue.loading();
  }

  /// Handle repository changes
  void _onAlarmsChanged() {
    final alarms = _repository.alarmsNotifier.value;
    state = AsyncValue.data(alarms);
  }

  /// Load alarms from repository
  Future<void> _loadAlarms() async {
    state = const AsyncValue.loading();
    try {
      final alarms = await _repository.getAll();
      state = AsyncValue.data(alarms);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Refresh alarms from repository
  Future<void> refresh() async {
    await _loadAlarms();
  }

  /// Create or update an alarm
  Future<void> upsert(Alarm alarm) async {
    try {
      // Save to repository (recalculates next trigger)
      await _repository.upsert(alarm);

      // Schedule with platform alarm scheduler
      await AlarmSchedulerService.scheduleAlarmFromModel(alarm);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Delete an alarm
  Future<void> delete(String id) async {
    try {
      // Cancel scheduled alarm
      await AlarmSchedulerService.cancelAlarmById(id);

      // Delete from repository
      await _repository.delete(id);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Toggle alarm enabled state
  Future<void> toggleEnabled(String id, bool enabled) async {
    try {
      if (enabled) {
        // When enabling, get the alarm and recalculate trigger time via upsert
        final alarm = await _repository.getById(id);
        if (alarm != null) {
          final enabledAlarm = alarm.copyWith(enabled: true);
          await upsert(enabledAlarm); // Recalculates nextTriggerAtLocal
        }
      } else {
        // When disabling, preserve nextTriggerAtLocal to maintain sort position
        await _repository.setEnabled(id, false);
        // Cancel scheduled alarm
        await AlarmSchedulerService.cancelAlarmById(id);
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Increment snooze count for an alarm and update nextTriggerAtLocal to snooze time
  /// Returns true if snooze is allowed, false if max count reached
  Future<bool> incrementSnoozeCount(String id, DateTime snoozeTime) async {
    try {
      final alarm = await _repository.getById(id);
      if (alarm == null) return false;

      // Check if we've reached max snooze count
      if (alarm.currentSnoozeCount >= alarm.snooze.maxCount) {
        return false; // Max snoozes reached
      }

      // Increment snooze count and set nextTriggerAtLocal to snooze time
      final updatedAlarm = alarm.copyWith(
        currentSnoozeCount: alarm.currentSnoozeCount + 1,
        nextTriggerAtLocal: snoozeTime,
      );

      // Use updateWithoutRecalculation to preserve the snooze time
      await _repository.updateWithoutRecalculation(updatedAlarm);
      return true; // Snooze allowed
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Reset snooze count (called when alarm is dismissed via missions)
  Future<void> resetSnoozeCount(String id) async {
    try {
      final alarm = await _repository.getById(id);
      if (alarm == null) return;

      final updatedAlarm = alarm.copyWith(currentSnoozeCount: 0);
      await _repository.upsert(updatedAlarm);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}

/// Provider for alarms list state
final alarmsProvider =
    NotifierProvider<AlarmsNotifier, AsyncValue<List<Alarm>>>(
      AlarmsNotifier.new,
    );
