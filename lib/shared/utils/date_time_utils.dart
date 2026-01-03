/// Utility class for date and time formatting operations
///
/// Provides consistent day name formatting and 12-hour/24-hour time conversions
/// used across alarms and modes features.
class DateTimeUtils {
  DateTimeUtils._(); // Private constructor to prevent instantiation

  // Day name constants
  static const List<String> _fullDayNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const List<String> _shortDayNames = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  static const List<String> _dayLetters = [
    'S',
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
  ];

  /// Get day name for a given weekday index
  ///
  /// [weekday] - 0 = Sunday, 1 = Monday, ..., 6 = Saturday
  /// [abbreviated] - if true, returns short form (e.g., "Mon"), otherwise full form (e.g., "Monday")
  ///
  /// Returns empty string if weekday is out of range
  static String getDayName(int weekday, {bool abbreviated = false}) {
    if (weekday < 0 || weekday >= 7) {
      return '';
    }
    return abbreviated ? _shortDayNames[weekday] : _fullDayNames[weekday];
  }

  /// Get single letter for a given weekday index
  ///
  /// [weekday] - 0 = Sunday, 1 = Monday, ..., 6 = Saturday
  ///
  /// Returns empty string if weekday is out of range
  static String getDayLetter(int weekday) {
    if (weekday < 0 || weekday >= 7) {
      return '';
    }
    return _dayLetters[weekday];
  }

  /// Convert 12-hour time to 24-hour format
  ///
  /// [hour12] - Hour in 12-hour format (1-12)
  /// [isAM] - true for AM, false for PM
  ///
  /// Returns hour in 24-hour format (0-23)
  static int to24Hour(int hour12, bool isAM) {
    if (hour12 == 12) {
      return isAM ? 0 : 12;
    }
    return isAM ? hour12 : hour12 + 12;
  }

  /// Convert 24-hour time to 12-hour format
  ///
  /// [hour24] - Hour in 24-hour format (0-23)
  ///
  /// Returns a record with:
  /// - hour: Hour in 12-hour format (1-12)
  /// - isAM: true for AM, false for PM
  static ({int hour, bool isAM}) to12Hour(int hour24) {
    final isAM = hour24 < 12;
    final hour = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    return (hour: hour, isAM: isAM);
  }
}
