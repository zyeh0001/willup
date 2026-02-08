/// Utility class for duration formatting operations
///
/// Provides consistent duration formatting across alarms and modes features.
class DurationFormatter {
  DurationFormatter._(); // Private constructor to prevent instantiation

  /// Format duration as "1h 30m" or "30 min"
  ///
  /// Used by: Modes list, Mode settings
  ///
  /// Examples:
  /// - 90 minutes → "1h 30m"
  /// - 60 minutes → "1h"
  /// - 30 minutes → "30 min"
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      if (minutes == 0) {
        return '${hours}h';
      }
      return '${hours}h ${minutes}m';
    }
    return '$minutes min';
  }

  /// Format duration as "HH:MM:SS" for timer display
  ///
  /// Used by: Mode session screen countdown timer
  ///
  /// Examples:
  /// - 3661 seconds → "01:01:01"
  /// - 61 seconds → "00:01:01"
  /// - 0 seconds → "00:00:00"
  static String formatTimer(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  /// Format time until future event (e.g., "2 hours 30 minutes" or "30 minutes")
  ///
  /// Used by: Alarm creation success message
  ///
  /// Returns singular/plural form automatically:
  /// - 1 hour → "1 hour"
  /// - 2 hours → "2 hours"
  /// - 2 hours 30 minutes → "2 hours 30 minutes"
  /// - 1 hour 1 minute → "1 hour 1 minute"
  /// - 1 minute → "1 minute"
  /// - 30 minutes → "30 minutes"
  static String formatTimeUntil(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0 && minutes > 0) {
      final hourStr = '$hours ${hours == 1 ? 'hour' : 'hours'}';
      final minStr = '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
      return '$hourStr $minStr';
    } else if (hours > 0) {
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    }
    return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }

  /// Format a future DateTime as "Wed 6:00 PM"
  ///
  /// Used by: Alarm creation success message when alarm is >24 hours away
  ///
  /// Examples:
  /// - Wednesday at 6:00 PM → "Wed 6:00 PM"
  /// - Monday at 8:30 AM → "Mon 8:30 AM"
  static String formatFutureDateTime(DateTime dateTime) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    // DateTime.weekday is 1-7 (Mon-Sun), clamp for safety
    final weekdayIndex = (dateTime.weekday - 1).clamp(0, 6);
    final weekday = weekdays[weekdayIndex];

    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final isAM = hour < 12;
    final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final period = isAM ? 'AM' : 'PM';

    final minuteStr = minute.toString().padLeft(2, '0');
    return '$weekday $hour12:$minuteStr $period';
  }
}
