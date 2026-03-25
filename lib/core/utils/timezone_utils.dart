import 'package:timezone/timezone.dart' as tz;

/// Utility class for timezone-aware date/time operations.
///
/// All alarm trigger calculations should use these methods instead of
/// naive DateTime.now() to ensure correct behavior across timezones.
class TimezoneUtils {
  /// Returns the current time as a timezone-aware TZDateTime using the local timezone.
  ///
  /// This should be used instead of DateTime.now() for all alarm-related
  /// time comparisons to ensure consistent behavior.
  static tz.TZDateTime nowLocal() {
    return tz.TZDateTime.now(tz.local);
  }

  /// Returns a TZDateTime for the given date components in the local timezone.
  ///
  /// Use this instead of DateTime() constructor for alarm scheduling.
  static tz.TZDateTime localDateTime(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
    int second = 0,
  ]) {
    return tz.TZDateTime(tz.local, year, month, day, hour, minute, second);
  }

  /// Converts a naive DateTime to a timezone-aware TZDateTime in local timezone.
  static tz.TZDateTime fromLocal(DateTime dateTime) {
    return tz.TZDateTime(
      tz.local,
      dateTime.year,
      dateTime.month,
      dateTime.day,
      dateTime.hour,
      dateTime.minute,
      dateTime.second,
    );
  }
}
