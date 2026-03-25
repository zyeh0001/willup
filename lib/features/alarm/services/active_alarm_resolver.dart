import 'package:flutter/foundation.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/core/utils/timezone_utils.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/models/alarm.dart';

/// Resolves which alarm instance is currently ringing.
/// Prefers the native foreground service state, with schedule-based fallback.
class ActiveAlarmResolver {
  const ActiveAlarmResolver(this.alarms);

  final List<Alarm> alarms;

  /// Attempts to resolve the active alarm using native state or fallbacks.
  Future<Alarm?> resolve() async {
    final nativeMatch = await _resolveViaNativeId();
    return nativeMatch ?? _resolveBySchedule();
  }

  /// Uses locally-available schedule heuristics to guess the active alarm.
  Alarm? resolveByScheduleOnly() {
    return _resolveBySchedule();
  }

  Future<Alarm?> _resolveViaNativeId() async {
    try {
      final activeId = await NativeAlarmService.getActiveAlarmId();
      if (activeId == -1) return null;

      for (final alarm in alarms) {
        if (alarm.nativeId == activeId) {
          return alarm;
        }
      }
    } catch (e, stack) {
      debugPrint('Failed to resolve native alarm id: $e\n$stack');
    }
    return null;
  }

  Alarm? _resolveBySchedule() {
    if (alarms.isEmpty) return null;

    // Use timezone-aware now to ensure correct comparison with TZDateTime triggers
    final now = TimezoneUtils.nowLocal();

    final overdue =
        alarms
            .where(
              (alarm) =>
                  alarm.enabled &&
                  alarm.nextTriggerAtLocal != null &&
                  !alarm.nextTriggerAtLocal!.isAfter(now),
            )
            .toList()
          ..sort(
            (a, b) => a.nextTriggerAtLocal!.compareTo(
              b.nextTriggerAtLocal!,
            ), // Earliest overdue first
          );

    if (overdue.isNotEmpty) {
      return overdue.first;
    }

    final upcoming =
        alarms
            .where((alarm) => alarm.enabled && alarm.nextTriggerAtLocal != null)
            .toList()
          ..sort(
            (a, b) => a.nextTriggerAtLocal!.compareTo(b.nextTriggerAtLocal!),
          );

    return upcoming.isNotEmpty ? upcoming.first : null;
  }
}
