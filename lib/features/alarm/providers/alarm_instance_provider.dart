import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm_instance.dart';
import 'package:willup/features/alarm/models/mission_progress.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:uuid/uuid.dart';

/// Provider for managing the current alarm instance state
/// Tracks alarm trigger flow: ringing → pausedForMission → dismissed
class AlarmInstanceNotifier extends Notifier<AlarmInstance?> {
  @override
  AlarmInstance? build() {
    return null; // No active alarm instance by default
  }

  /// Create a new alarm instance when an alarm fires
  /// Called by the alarm ringing screen when it loads
  void createInstance({
    required String alarmId,
    required DateTime scheduledAt,
  }) {
    final instance = AlarmInstance(
      instanceId: const Uuid().v4(),
      alarmId: alarmId,
      scheduledAt: scheduledAt,
      firedAt: DateTime.now(),
      state: AlarmState.ringing,
      snoozedUntil: null,
      missionProgress: const [],
      dismissalReason: null,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    state = instance;
  }

  /// Transition to paused state when user starts a mission
  void pauseForMission() {
    if (state == null) return;

    state = state!.copyWith(
      state: AlarmState.pausedForMission,
      updatedAt: DateTime.now(),
    );
  }

  /// Update mission progress during mission execution
  void updateMissionProgress(MissionProgress progress) {
    if (state == null) return;

    // Add progress to the list
    final updatedProgress = [...state!.missionProgress, progress];

    state = state!.copyWith(
      missionProgress: updatedProgress,
      updatedAt: DateTime.now(),
    );
  }

  /// Snooze the alarm
  void snooze(int minutesFromNow) {
    if (state == null) return;

    final snoozeUntil = DateTime.now().add(Duration(minutes: minutesFromNow));

    state = state!.copyWith(
      state: AlarmState.snoozed,
      snoozedUntil: snoozeUntil,
      updatedAt: DateTime.now(),
    );
  }

  /// Dismiss the alarm after missions complete
  /// For recurring alarms, this will trigger rescheduling
  Future<void> dismiss({required String reason}) async {
    if (state == null) return;

    final dismissedInstance = state!.copyWith(
      state: AlarmState.dismissed,
      dismissalReason: reason,
      updatedAt: DateTime.now(),
    );

    // Get the original alarm to check if it's recurring
    final alarmsAsync = ref.read(alarmsProvider);
    await alarmsAsync.maybeWhen(
      data: (alarms) async {
        final alarm = alarms.where((a) => a.id == state!.alarmId).firstOrNull;

        if (alarm != null) {
          // Check if alarm is recurring by checking the recurrence type
          if (alarm.recurrence is WeeklyRecurrence) {
            // Recurring alarm: update the alarm to trigger next occurrence
            // This will recalculate nextTriggerAtLocal and reschedule
            final updatedAlarm = alarm.copyWith(
              lastTriggerAtLocal: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            ref.read(alarmsProvider.notifier).upsert(updatedAlarm);
          } else {
            // One-time alarm: disable it after dismissal
            ref.read(alarmsProvider.notifier).toggleEnabled(alarm.id, false);
          }
        }
      },
      orElse: () async {},
    );

    // Update state to dismissed
    state = dismissedInstance;

    // Clear the instance after a short delay
    Future.delayed(const Duration(seconds: 1), () {
      state = null;
    });
  }

  /// Mark alarm as expired (timeout without action)
  void expire() {
    if (state == null) return;

    state = state!.copyWith(
      state: AlarmState.expired,
      dismissalReason: 'Timeout without action',
      updatedAt: DateTime.now(),
    );

    // Clear after delay
    Future.delayed(const Duration(seconds: 1), () {
      state = null;
    });
  }
}

/// Provider for the current alarm instance
final alarmInstanceProvider =
    NotifierProvider<AlarmInstanceNotifier, AlarmInstance?>(
      AlarmInstanceNotifier.new,
    );
