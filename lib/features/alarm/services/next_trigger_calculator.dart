import 'package:timezone/timezone.dart' as tz;
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';

/// Service for calculating the next trigger time for an alarm
class NextTriggerCalculator {
  /// Calculates the next trigger time for the given alarm
  /// Returns null if alarm is disabled or no future trigger exists
  static DateTime? calculateNext(Alarm alarm) {
    if (!alarm.enabled) {
      return null;
    }

    final location = tz.getLocation(alarm.timezone);
    final now = tz.TZDateTime.now(location);

    return alarm.recurrence.when(
      oneTime: (dateLocal) => _calculateOneTime(
        dateLocal,
        alarm.timeLocal.hour,
        alarm.timeLocal.minute,
        location,
        now,
      ),
      weekly: (days) => _calculateWeekly(
        days,
        alarm.timeLocal.hour,
        alarm.timeLocal.minute,
        location,
        now,
      ),
    );
  }

  /// Calculate next trigger for one-time alarm
  static DateTime? _calculateOneTime(
    DateTime dateLocal,
    int hour,
    int minute,
    tz.Location location,
    tz.TZDateTime now,
  ) {
    // Combine date with time
    final trigger = tz.TZDateTime(
      location,
      dateLocal.year,
      dateLocal.month,
      dateLocal.day,
      hour,
      minute,
    );

    // Only return if it's in the future
    return trigger.isAfter(now) ? trigger : null;
  }

  /// Calculate next trigger for weekly recurring alarm
  /// Returns SINGLE next occurrence, not multiple instances
  static DateTime? _calculateWeekly(
    Set<int> days,
    int hour,
    int minute,
    tz.Location location,
    tz.TZDateTime now,
  ) {
    if (days.isEmpty) {
      return null;
    }

    // Start from today
    tz.TZDateTime candidate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // If today's alarm time has passed, start checking from tomorrow
    if (candidate.isBefore(now) || candidate.isAtSameMomentAs(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }

    // Search for next occurrence within the next 7 days
    for (int i = 0; i < 7; i++) {
      final weekday = candidate.weekday % 7; // Convert to 0=Sun, 1=Mon, etc.

      if (days.contains(weekday)) {
        return candidate;
      }

      candidate = candidate.add(const Duration(days: 1));
    }

    // Should never reach here if days is not empty
    return null;
  }
}
