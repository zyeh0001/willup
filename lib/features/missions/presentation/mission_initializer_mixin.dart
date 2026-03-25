import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/services/alarm_config_saver.dart';

/// Mixin for mission execution screens that ensures proper initialization order.
///
/// Critical fix: This mixin ensures alarm config is saved BEFORE pausing the alarm.
/// If the 30-second timeout fires before config is saved, the native
/// MissionTimeoutReceiver would not find the saved config to resume the alarm.
///
/// Usage:
/// 1. Add `with MissionInitializerMixin` to your state class
/// 2. Call `await initMissionWithConfig()` in initState instead of pauseAlarm()
/// 3. Provide the required getters for alarmId and previewMode
mixin MissionInitializerMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  /// The alarm ID for this mission. Must be overridden by implementing class.
  String get missionAlarmId;

  /// Whether this is preview mode (no alarm context). Must be overridden.
  bool get missionPreviewMode;

  /// Whether mission initialization is complete
  bool _missionInitialized = false;
  bool get missionInitialized => _missionInitialized;

  /// Initializes the mission by saving config BEFORE pausing the alarm.
  ///
  /// This is the correct order to prevent race conditions with the timeout:
  /// 1. Save alarm config to SharedPreferences
  /// 2. Pause the alarm (native side starts 30-second timeout)
  ///
  /// Call this in initState instead of calling pauseAlarm() directly.
  Future<void> initMissionWithConfig() async {
    if (missionPreviewMode) {
      debugPrint('🎯 Preview mode: skipping alarm pause and config save');
      _missionInitialized = true;
      return;
    }

    try {
      // Step 1: Save config FIRST (critical for timeout resume)
      debugPrint('💾 Saving alarm config before pausing...');
      await AlarmConfigSaver.saveFromProvider(
        ref.read(alarmsProvider),
        missionAlarmId,
      );
      debugPrint('✅ Alarm config saved successfully');

      // Step 2: NOW pause the alarm (stops ringing, marks mission active)
      debugPrint('⏸️ Pausing alarm for mission execution...');
      final nativeId = AlarmIdUtils.toNativeId(missionAlarmId);
      await NativeAlarmService.stopAlarmService(alarmId: nativeId);
      await NativeAlarmService.setMissionActive(missionAlarmId, nativeId: nativeId);
      debugPrint('✅ Alarm paused, mission marked active');

      _missionInitialized = true;
    } catch (e) {
      debugPrint('❌ Error initializing mission: $e');
      // Still mark as initialized to avoid blocking the mission
      _missionInitialized = true;
    }
  }
}
