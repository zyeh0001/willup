import 'dart:io';
import 'package:flutter/services.dart';

/// NativeAlarmService - Interface to native Android AlarmManager
/// Schedules alarms that trigger even when app is closed or phone is sleeping
class NativeAlarmService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.willup/alarm',
  );

  /// Schedule an alarm at the specified DateTime
  /// Uses native AlarmManager to ensure reliable triggering
  static Future<void> scheduleAlarm({
    required int id,
    required DateTime dateTime,
    String? title,
    String? body,
    String? soundType,
    String? soundUri,
    bool? soundLoop,
    bool? extraLoud,
    bool? vibrationEnabled,
  }) async {
    if (!Platform.isAndroid) {
      // iOS implementation would go here in the future
      return;
    }

    await _channel.invokeMethod('scheduleAlarm', {
      'id': id,
      'timestamp': dateTime.millisecondsSinceEpoch,
      'title': title ?? 'WillUp Alarm',
      'body': body ?? 'Time to rise and complete your mission!',
      'soundType': soundType ?? 'systemRingtone',
      'soundUri': soundUri ?? 'default',
      'soundLoop': soundLoop ?? true,
      'extraLoud': extraLoud ?? false,
      'vibrationEnabled': vibrationEnabled ?? true,
    });
  }

  /// Cancel a scheduled alarm by ID
  static Future<void> cancelAlarm(int id) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('cancelAlarm', {'id': id});
  }

  /// Stop the alarm foreground service (called when missions are complete)
  static Future<void> stopAlarmService() async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('stopAlarmService');
  }

  /// Check if an alarm is currently active (ringing)
  static Future<bool> isAlarmActive() async {
    if (!Platform.isAndroid) return false;

    final result = await _channel.invokeMethod('isAlarmActive');
    return result == true;
  }

  /// Get the ID of the currently active alarm (-1 if none)
  static Future<int> getActiveAlarmId() async {
    if (!Platform.isAndroid) return -1;

    final result = await _channel.invokeMethod('getActiveAlarmId');
    return result ?? -1;
  }

  /// Get the ID of the alarm with an active mission (-1 if none)
  static Future<int> getActiveMissionId() async {
    if (!Platform.isAndroid) return -1;

    final result = await _channel.invokeMethod('getActiveMissionId');
    return result ?? -1;
  }

  /// Schedule a mission timeout using native AlarmManager
  /// This ensures the timeout fires even if app is backgrounded or phone sleeps
  static Future<void> scheduleMissionTimeout({
    required String alarmId,
    required int timeoutSeconds,
  }) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('scheduleMissionTimeout', {
      'alarmId': alarmId,
      'timeoutSeconds': timeoutSeconds,
      'alarmHash': alarmId.hashCode,
    });
  }

  /// Cancel a scheduled mission timeout
  static Future<void> cancelMissionTimeout(String alarmId) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('cancelMissionTimeout', {'alarmId': alarmId});
  }

  /// Mark a mission as active to prevent other alarms from interrupting
  static Future<void> setMissionActive(String alarmId) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('setMissionActive', {'alarmId': alarmId});
  }

  /// Clear the active mission state
  static Future<void> clearMissionActive({String? alarmId}) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod(
      'clearMissionActive',
      alarmId == null ? <String, dynamic>{} : {'alarmId': alarmId},
    );
  }
}
