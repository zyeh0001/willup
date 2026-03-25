import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';

/// Service for calculating the next trigger time for an alarm.
///
/// Handles DST transitions:
/// - Spring forward: If alarm time doesn't exist (e.g., 2:30 AM skipped),
///   the alarm triggers at the next valid time after the gap.
/// - Fall back: If alarm time exists twice (e.g., 1:30 AM occurs twice),
///   the alarm triggers on the first occurrence (before DST ends).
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
    tz.TZDateTime candidate = _createTZDateTimeWithDSTHandling(
      location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // If today's alarm time has passed, start checking from tomorrow
    if (candidate.isBefore(now) || candidate.isAtSameMomentAs(now)) {
      candidate = _addDayWithDSTHandling(candidate, location, hour, minute);
    }

    // Search for next occurrence within the next 7 days
    for (int i = 0; i < 7; i++) {
      // Convert Dart's 1=Mon...7=Sun to app's 0=Sun...6=Sat format
      final weekday = candidate.weekday == 7 ? 0 : candidate.weekday;

      if (days.contains(weekday)) {
        return candidate;
      }

      candidate = _addDayWithDSTHandling(candidate, location, hour, minute);
    }

    // Should never reach here if days is not empty
    return null;
  }

  /// Create a TZDateTime with DST handling.
  ///
  /// During spring forward, if the requested time doesn't exist,
  /// TZDateTime constructor automatically adjusts to the next valid time.
  /// During fall back, TZDateTime uses the first occurrence (before DST ends).
  static tz.TZDateTime _createTZDateTimeWithDSTHandling(
    tz.Location location,
    int year,
    int month,
    int day,
    int hour,
    int minute,
  ) {
    // TZDateTime constructor handles DST transitions:
    // - Spring forward: adjusts to next valid time after the gap
    // - Fall back: uses first occurrence (standard time, before DST ends)
    final result = tz.TZDateTime(location, year, month, day, hour, minute);

    // Log if DST adjustment occurred (hour differs from requested)
    if (result.hour != hour) {
      debugPrint(
        '⏰ DST adjustment: requested $hour:$minute, got ${result.hour}:${result.minute} '
        'on $year-$month-$day',
      );
    }

    return result;
  }

  /// Add one day while preserving the intended alarm time, handling DST.
  ///
  /// Simply adding Duration(days: 1) can shift the time during DST transitions.
  /// This method recreates the TZDateTime with the same hour/minute on the next day.
  static tz.TZDateTime _addDayWithDSTHandling(
    tz.TZDateTime current,
    tz.Location location,
    int intendedHour,
    int intendedMinute,
  ) {
    // Move to next calendar day
    final nextDay = current.add(const Duration(days: 1));

    // Recreate with intended time on the new date
    // This ensures we get the correct time even across DST boundaries
    return _createTZDateTimeWithDSTHandling(
      location,
      nextDay.year,
      nextDay.month,
      nextDay.day,
      intendedHour,
      intendedMinute,
    );
  }
}
