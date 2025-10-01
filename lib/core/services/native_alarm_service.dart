import 'dart:io';
import 'package:flutter/services.dart';

/// NativeAlarmService - Interface to native Android AlarmManager
/// Schedules alarms that trigger even when app is closed or phone is sleeping
class NativeAlarmService {
  static const MethodChannel _channel = MethodChannel('com.example.willup/alarm');

  /// Schedule an alarm at the specified DateTime
  /// Uses native AlarmManager to ensure reliable triggering
  static Future<void> scheduleAlarm({
    required int id,
    required DateTime dateTime,
    String? title,
    String? body,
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
    });
  }

  /// Cancel a scheduled alarm by ID
  static Future<void> cancelAlarm(int id) async {
    if (!Platform.isAndroid) return;

    await _channel.invokeMethod('cancelAlarm', {'id': id});
  }
}
