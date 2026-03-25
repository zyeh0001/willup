import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/core/services/native_alarm_service.dart';

/// Service for cleaning up stale alarm config entries from SharedPreferences.
///
/// When the app force-closes during a mission, the alarm config may remain
/// in SharedPreferences. This service cleans up orphaned configs on app launch
/// to prevent stale data from affecting future alarm behavior.
class StaleConfigCleaner {
  /// Cleans up stale alarm configs on app launch.
  ///
  /// Should be called during app initialization. If no alarm or mission is
  /// currently active, all alarm config entries are removed.
  static Future<void> cleanupOnLaunch() async {
    try {
      final activeId = await NativeAlarmService.getActiveAlarmId();
      final activeMissionId = await NativeAlarmService.getActiveMissionId();

      // If no active alarm or mission, clean up all config entries
      if (activeId == -1 && activeMissionId == -1) {
        await _clearAllAlarmConfigs();
        debugPrint('🧹 StaleConfigCleaner: No active alarm/mission, cleared stale configs');
      } else {
        debugPrint('🧹 StaleConfigCleaner: Active alarm/mission found, skipping cleanup');
      }
    } catch (e) {
      debugPrint('❌ StaleConfigCleaner: Error during cleanup: $e');
      // Don't rethrow - cleanup failure shouldn't block app startup
    }
  }

  /// Clears all alarm config entries from SharedPreferences.
  static Future<void> _clearAllAlarmConfigs() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().toList();

    int removedCount = 0;
    for (final key in keys) {
      // Match both old format (alarm_<id>_*) and new JSON format (alarm_<id>_config)
      if (key.startsWith('alarm_')) {
        await prefs.remove(key);
        removedCount++;
      }
    }

    if (removedCount > 0) {
      debugPrint('🧹 Removed $removedCount stale alarm config entries');
    }
  }
}
