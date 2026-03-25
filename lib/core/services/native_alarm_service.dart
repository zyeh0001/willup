import 'dart:io';
import 'package:flutter/services.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';

/// NativeAlarmService - Interface to native Android AlarmManager
/// Schedules alarms that trigger even when app is closed or phone is sleeping
class NativeAlarmService {
  static const MethodChannel _channel = MethodChannel(
    'com.willup.app/alarm',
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
  /// If alarmId is provided, only stops if it matches the active alarm
  static Future<bool> stopAlarmService({int? alarmId}) async {
    if (!Platform.isAndroid) return true;

    final result = await _channel.invokeMethod(
      'stopAlarmService',
      alarmId != null ? {'alarmId': alarmId} : null,
    );
    return result == true;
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

  /// Get the UUID of the alarm with an active mission (null if none)
  static Future<String?> getActiveMissionUuid() async {
    if (!Platform.isAndroid) return null;

    final result = await _channel.invokeMethod('getActiveMissionUuid');
    return result as String?;
  }

  /// Set snooze state when user snoozes an alarm
  /// [alarmId] is the UUID string, [nativeId] is the computed native int ID
  /// [snoozeEndTimeMs] is the timestamp when snooze will end
  static Future<void> setSnoozeActive(
    String alarmId, {
    required int nativeId,
    required int snoozeEndTimeMs,
  }) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('setSnoozeActive', {
      'alarmId': alarmId,
      'nativeId': nativeId,
      'snoozeEndTime': snoozeEndTimeMs,
    });
  }

  /// Clear snooze state. If alarmId is provided, only clears if it matches.
  static Future<void> clearSnoozeActive({String? alarmId, int? nativeId}) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('clearSnoozeActive', {
      if (alarmId != null) 'alarmId': alarmId,
      if (nativeId != null) 'nativeId': nativeId,
    });
  }

  /// Get the UUID of the snoozed alarm (null if none or stale)
  static Future<String?> getSnoozeUuid() async {
    if (!Platform.isAndroid) return null;

    final result = await _channel.invokeMethod('getSnoozeUuid');
    return result as String?;
  }

  /// Schedule a mission timeout using native AlarmManager
  /// This ensures the timeout fires even if app is backgrounded or phone sleeps
  static Future<void> scheduleMissionTimeout({
    required String alarmId,
    required int timeoutSeconds,
  }) async {
    if (!Platform.isAndroid) return;

    // Use AlarmIdUtils.toNativeId() to compute the same native ID used by alarm scheduling
    // This ensures the timeout-resumed alarm can be matched with the original alarm
    final nativeId = AlarmIdUtils.toNativeId(alarmId);

    await _channel.invokeMethod('scheduleMissionTimeout', {
      'alarmId': alarmId,
      'timeoutSeconds': timeoutSeconds,
      'alarmHash': nativeId,
    });
  }

  /// Cancel a scheduled mission timeout
  static Future<void> cancelMissionTimeout(String alarmId) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('cancelMissionTimeout', {'alarmId': alarmId});
  }

  /// Mark a mission as active to prevent other alarms from interrupting
  /// [alarmId] is the UUID string, [nativeId] is the computed native int ID
  static Future<void> setMissionActive(String alarmId, {int? nativeId}) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('setMissionActive', {
      'alarmId': alarmId,
      'nativeId': nativeId,
    });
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
