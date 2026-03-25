import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';

/// Saves alarm configuration to SharedPreferences for timeout resume.
/// Used by mission screens to ensure the native MissionTimeoutReceiver
/// can resume the alarm with correct settings if the user force-closes the app.
///
/// Uses atomic JSON persistence to prevent partial writes that could leave
/// config in an inconsistent state if the app crashes mid-save.
class AlarmConfigSaver {
  /// Save alarm configuration for timeout resume.
  /// Call this when starting a mission to ensure timeout resume uses correct settings.
  ///
  /// Uses a single JSON object for atomic persistence - either all fields are
  /// saved or none, preventing partial/corrupt config states.
  static Future<void> saveForTimeout(Alarm alarm) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Extract alarm sound configuration using helper methods
      final soundType = _extractSoundType(alarm.sound);
      final soundUri = _extractSoundUri(alarm.sound);
      final soundLoop = _extractSoundLoop(alarm.sound);

      // Create atomic config object
      final config = {
        'title': alarm.label.isEmpty ? 'WillUp Alarm' : alarm.label,
        'soundType': soundType,
        'soundUri': soundUri,
        'soundLoop': soundLoop,
        'extraLoud': alarm.volumeRamp.enabled,
        'vibrationEnabled': alarm.vibration.enabled,
      };

      // Single atomic write - all or nothing
      await prefs.setString('alarm_${alarm.id}_config', jsonEncode(config));

      debugPrint(
        '💾 Saved alarm config for timeout: sound=$soundType, uri=$soundUri, '
        'vibration=${alarm.vibration.enabled}, extraLoud=${alarm.volumeRamp.enabled}',
      );
    } catch (e) {
      debugPrint('Failed to save alarm configuration for timeout: $e');
    }
  }

  /// Extract sound type string from AlarmSound.
  static String _extractSoundType(AlarmSound sound) {
    if (sound is SystemRingtone) {
      return 'systemRingtone';
    } else if (sound is AppAsset) {
      return 'appAsset';
    } else if (sound is FileUri) {
      return 'fileUri';
    }
    return 'systemRingtone';
  }

  /// Extract sound URI/path from AlarmSound.
  static String _extractSoundUri(AlarmSound sound) {
    if (sound is SystemRingtone) {
      return sound.ringtoneId;
    } else if (sound is AppAsset) {
      return sound.assetPath;
    } else if (sound is FileUri) {
      return sound.uri;
    }
    return 'default';
  }

  /// Extract sound loop setting from AlarmSound.
  static bool _extractSoundLoop(AlarmSound sound) {
    if (sound is SystemRingtone) {
      return sound.loop;
    } else if (sound is AppAsset) {
      return sound.loop;
    } else if (sound is FileUri) {
      return sound.loop;
    }
    return true;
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
  /// Uses atomic single-key removal matching the atomic save format.
  static Future<void> clearForAlarm(String alarmId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Single atomic key removal
      await prefs.remove('alarm_${alarmId}_config');
      debugPrint('🗑️ Cleared alarm config for: $alarmId');
    } catch (e) {
      debugPrint('Failed to clear alarm configuration: $e');
    }
  }

  /// Load saved alarm configuration for a given alarm ID.
  /// Returns null if no config exists or if config is invalid.
  static Future<Map<String, dynamic>?> loadConfig(String alarmId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = prefs.getString('alarm_${alarmId}_config');
      if (configJson == null) return null;
      return jsonDecode(configJson) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Failed to load alarm configuration: $e');
      return null;
    }
  }
}
