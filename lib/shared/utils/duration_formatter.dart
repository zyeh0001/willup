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

  /// Format time until future event (e.g., "2 hours" or "30 minutes")
  ///
  /// Used by: Alarm creation success message
  ///
  /// Returns singular/plural form automatically:
  /// - 1 hour → "1 hour"
  /// - 2 hours → "2 hours"
  /// - 1 minute → "1 minute"
  /// - 30 minutes → "30 minutes"
  static String formatTimeUntil(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    }
    return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }
}
