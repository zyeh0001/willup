import 'dart:developer' as developer;

import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/services/next_trigger_calculator.dart';

/// AlarmSchedulerService - Wrapper for NativeAlarmService
/// Provides a clean API for scheduling alarms with support for recurring alarms
class AlarmSchedulerService {
  static void _log(String message) {
    developer.log(message, name: 'AlarmScheduler');
  }

  static Future<void> init() async {
    // No initialization needed - native alarm manager is ready
  }

  /// Schedule an alarm using the Alarm model
  /// Automatically calculates next trigger time using NextTriggerCalculator
  /// Returns the scheduled DateTime or null if alarm is disabled
  static Future<DateTime?> scheduleAlarmFromModel(Alarm alarm) async {
    if (!alarm.enabled) {
      // Cancel if alarm is disabled
      await cancelAlarm(alarm.id.hashCode);
      return null;
    }

    final nextTrigger = NextTriggerCalculator.calculateNext(alarm);

    if (nextTrigger == null) {
      // No future trigger time (e.g., one-time alarm in the past)
      await cancelAlarm(alarm.id.hashCode);
      return null;
    }

    // Extract alarm sound configuration
    String soundType;
    String soundUri;
    bool soundLoop;

    final sound = alarm.sound;
    _log('🔊 Alarm sound type: ${sound.runtimeType}');
    _log('🔊 Full alarm sound: $sound');

    if (sound is SystemRingtone) {
      soundType = 'systemRingtone';
      soundUri = sound.ringtoneId;
      soundLoop = sound.loop;
    } else if (sound is AppAsset) {
      soundType = 'appAsset';
      soundUri = sound.assetPath;
      soundLoop = sound.loop;
    } else if (sound is FileUri) {
      soundType = 'fileUri';
      soundUri = sound.uri;
      soundLoop = sound.loop;
    } else {
      // Fallback to default
      soundType = 'systemRingtone';
      soundUri = 'default';
      soundLoop = true;
    }

    _log('🔊 Scheduling with soundType=$soundType, soundUri=$soundUri');
    _log('📳 Vibration enabled: ${alarm.vibration.enabled}');

    // Schedule the alarm using the alarm ID's hash code as integer ID
    await NativeAlarmService.scheduleAlarm(
      id: alarm.id.hashCode,
      dateTime: nextTrigger,
      title: alarm.label.isEmpty ? 'WillUp Alarm' : alarm.label,
      soundType: soundType,
      soundUri: soundUri,
      soundLoop: soundLoop,
      extraLoud: alarm.volumeRamp.enabled,
      vibrationEnabled: alarm.vibration.enabled,
    );

    return nextTrigger;
  }

  /// Schedule an alarm with explicit date/time (legacy support)
  static Future<void> scheduleAlarm({
    required int id,
    required DateTime dateTime,
  }) async {
    await NativeAlarmService.scheduleAlarm(id: id, dateTime: dateTime);
  }

  /// Cancel an alarm by string ID (converts to hash code)
  static Future<void> cancelAlarmById(String id) async {
    await NativeAlarmService.cancelAlarm(id.hashCode);
  }

  /// Cancel an alarm by integer ID (legacy support)
  static Future<void> cancelAlarm(int id) async {
    await NativeAlarmService.cancelAlarm(id);
  }
}
