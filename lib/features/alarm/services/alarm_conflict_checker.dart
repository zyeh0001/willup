import 'package:willup/features/alarm/models/alarm.dart';

/// Service for detecting alarm scheduling conflicts.
///
/// Prevents silent alarm drops when two alarms are scheduled at the same time
/// or when snooze times overlap with scheduled alarms.
class AlarmConflictChecker {
  /// Conflict window in minutes. Alarms within this window are considered conflicting.
  static const int conflictWindowMinutes = 1;

  /// Finds an alarm that conflicts with the given trigger time.
  ///
  /// Returns the conflicting [Alarm] if one exists within ±[conflictWindowMinutes]
  /// of [triggerTime], or `null` if no conflict.
  ///
  /// [triggerTime] - The time to check for conflicts
  /// [alarms] - List of alarms to check against
  /// [excludeId] - Optional alarm ID to exclude from conflict checking (for editing existing alarm)
  static Alarm? findConflictingAlarm(
    DateTime triggerTime,
    List<Alarm> alarms, {
    String? excludeId,
  }) {
    final windowStart = triggerTime.subtract(
      const Duration(minutes: conflictWindowMinutes),
    );
    final windowEnd = triggerTime.add(
      const Duration(minutes: conflictWindowMinutes),
    );

    for (final alarm in alarms) {
      // Skip disabled alarms
      if (!alarm.enabled) continue;

      // Skip the alarm we're editing
      if (excludeId != null && alarm.id == excludeId) continue;

      // Skip alarms without a scheduled trigger
      final alarmTrigger = alarm.nextTriggerAtLocal;
      if (alarmTrigger == null) continue;

      // Check if alarm is within the conflict window
      if (alarmTrigger.isAfter(windowStart) &&
          alarmTrigger.isBefore(windowEnd)) {
        return alarm;
      }

      // Also check exact match
      if (alarmTrigger.isAtSameMomentAs(triggerTime)) {
        return alarm;
      }
    }

    return null;
  }

  /// Checks if a snooze time would conflict with any scheduled alarm.
  ///
  /// Returns the conflicting alarm if found, otherwise null.
  static Alarm? findSnoozeConflict(
    DateTime snoozeTime,
    List<Alarm> alarms,
    String currentAlarmId,
  ) {
    return findConflictingAlarm(
      snoozeTime,
      alarms,
      excludeId: currentAlarmId,
    );
  }

  /// Calculates an adjusted snooze time that avoids conflicts.
  ///
  /// If a conflict is detected, offsets the snooze time by +1 minute increments
  /// until no conflict exists (up to 5 attempts).
  ///
  /// Returns the adjusted snooze time (may be same as input if no conflict).
  static DateTime adjustSnoozeTimeForConflict(
    DateTime snoozeTime,
    List<Alarm> alarms,
    String currentAlarmId,
  ) {
    var adjustedTime = snoozeTime;
    var attempts = 0;
    const maxAttempts = 5;

    while (attempts < maxAttempts) {
      final conflict = findSnoozeConflict(
        adjustedTime,
        alarms,
        currentAlarmId,
      );

      if (conflict == null) {
        return adjustedTime;
      }

      // Offset by 1 minute
      adjustedTime = adjustedTime.add(const Duration(minutes: 1));
      attempts++;
    }

    // Return the last adjusted time even if still conflicting
    return adjustedTime;
  }
}
