import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';

/// Saves alarm configuration to SharedPreferences for timeout resume.
/// Used by mission screens to ensure the native MissionTimeoutReceiver
/// can resume the alarm with correct settings if the user force-closes the app.
class AlarmConfigSaver {
  /// Save alarm configuration for timeout resume.
  /// Call this when starting a mission to ensure timeout resume uses correct settings.
  static Future<void> saveForTimeout(Alarm alarm) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Extract alarm sound configuration
      String soundType;
      String soundUri;
      bool soundLoop;

      if (alarm.sound is SystemRingtone) {
        soundType = 'systemRingtone';
        soundUri = (alarm.sound as SystemRingtone).ringtoneId;
        soundLoop = (alarm.sound as SystemRingtone).loop;
      } else if (alarm.sound is AppAsset) {
        soundType = 'appAsset';
        soundUri = (alarm.sound as AppAsset).assetPath;
        soundLoop = (alarm.sound as AppAsset).loop;
      } else if (alarm.sound is FileUri) {
        soundType = 'fileUri';
        soundUri = (alarm.sound as FileUri).uri;
        soundLoop = (alarm.sound as FileUri).loop;
      } else {
        soundType = 'systemRingtone';
        soundUri = 'default';
        soundLoop = true;
      }

      // Save to SharedPreferences with alarm ID prefix
      await prefs.setString(
        'alarm_${alarm.id}_title',
        alarm.label.isEmpty ? 'WillUp Alarm' : alarm.label,
      );
      await prefs.setString(
        'alarm_${alarm.id}_sound_type',
        soundType,
      );
      await prefs.setString(
        'alarm_${alarm.id}_sound_uri',
        soundUri,
      );
      await prefs.setBool(
        'alarm_${alarm.id}_sound_loop',
        soundLoop,
      );
      await prefs.setBool(
        'alarm_${alarm.id}_extra_loud',
        alarm.volumeRamp.enabled,
      );
      await prefs.setBool(
        'alarm_${alarm.id}_vibration_enabled',
        alarm.vibration.enabled,
      );

      debugPrint(
        '💾 Saved alarm config for timeout: sound=$soundType, uri=$soundUri, '
        'vibration=${alarm.vibration.enabled}, extraLoud=${alarm.volumeRamp.enabled}',
      );
    } catch (e) {
      debugPrint('Failed to save alarm configuration for timeout: $e');
    }
  }

  /// Save alarm configuration from provider data.
  /// Convenience method for mission screens that have access to alarmsProvider.
  static Future<void> saveFromProvider(
    AsyncValue<List<Alarm>> alarmsAsync,
    String alarmId,
  ) async {
    await alarmsAsync.when(
      data: (alarms) async {
        final alarm = alarms.where((a) => a.id == alarmId).firstOrNull;
        if (alarm != null) {
          await saveForTimeout(alarm);
        }
      },
      loading: () async {},
      error: (_, _) async {},
    );
  }

  /// Clear saved alarm configuration after mission completes.
  static Future<void> clearForAlarm(String alarmId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('alarm_${alarmId}_title');
      await prefs.remove('alarm_${alarmId}_sound_type');
      await prefs.remove('alarm_${alarmId}_sound_uri');
      await prefs.remove('alarm_${alarmId}_sound_loop');
      await prefs.remove('alarm_${alarmId}_extra_loud');
      await prefs.remove('alarm_${alarmId}_vibration_enabled');
      debugPrint('🗑️ Cleared alarm config for: $alarmId');
    } catch (e) {
      debugPrint('Failed to clear alarm configuration: $e');
    }
  }
}
