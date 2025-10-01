import 'package:willup/core/services/native_alarm_service.dart';

/// AlarmSchedulerService - Wrapper for NativeAlarmService
/// Provides a clean API for scheduling alarms
class AlarmSchedulerService {
  static Future<void> init() async {
    // No initialization needed - native alarm manager is ready
  }

  static Future<void> scheduleAlarm({
    required int id,
    required DateTime dateTime,
  }) async {
    await NativeAlarmService.scheduleAlarm(
      id: id,
      dateTime: dateTime,
    );
  }

  static Future<void> cancelAlarm(int id) async {
    await NativeAlarmService.cancelAlarm(id);
  }
}
