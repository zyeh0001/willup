import 'package:willup/features/alarm/models/alarm.dart';

/// Extension on Alarm to provide a deterministic native ID for AlarmManager.
///
/// Using String.hashCode for native scheduler IDs can cause collisions.
/// This extension provides a collision-resistant integer ID by parsing
/// the first 8 hex characters of the UUID as a 31-bit positive integer.
extension AlarmIdExtension on Alarm {
  /// Returns a deterministic 31-bit positive integer ID for native alarm scheduling.
  ///
  /// The ID is derived from the first 8 hex characters of the UUID:
  /// - Parses as radix-16 integer (32 bits)
  /// - Applies bitmask 0x7FFFFFFF to ensure positive 31-bit int
  /// - Same UUID always produces same ID (deterministic)
  ///
  /// With 4 billion unique values, collision probability is astronomically low.
  int get nativeId => AlarmIdUtils.toNativeId(id);
}

/// Utility class for computing native alarm IDs from UUID strings.
class AlarmIdUtils {
  /// Computes a deterministic 31-bit positive integer ID from a UUID string.
  ///
  /// Uses the first 8 hex characters of the UUID.
  static int toNativeId(String uuidString) {
    return int.parse(uuidString.substring(0, 8), radix: 16) & 0x7FFFFFFF;
  }
}
