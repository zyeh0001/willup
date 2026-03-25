import 'package:willup/core/services/native_alarm_service.dart';

/// AlarmSoundService - Controller for alarm audio
///
/// Note: This service no longer manages audio playback directly.
/// Audio is now handled by AlarmForegroundService (native Android service).
/// This class provides a Flutter-friendly API to control that service.
class AlarmSoundService {
  static final AlarmSoundService _instance = AlarmSoundService._internal();
  factory AlarmSoundService() => _instance;
  AlarmSoundService._internal();

  /// Check if alarm is currently playing
  /// Delegates to native service
  Future<bool> get isPlaying async {
    return await NativeAlarmService.isAlarmActive();
  }

  /// Play alarm - NO-OP because alarm is started by native service
  /// Audio automatically starts when AlarmForegroundService is launched
  ///
  /// This method is kept for backwards compatibility with existing UI code
  @Deprecated(
    'Audio is now managed by AlarmForegroundService. This method does nothing.',
  )
  Future<void> playAlarm({
    bool fadeIn = true,
    int fadeDurationSeconds = 30,
  }) async {
    // NO-OP - audio is managed by native foreground service
    // The service automatically starts playing when alarm triggers
  }

  /// Stop the alarm by stopping the foreground service
  /// [alarmId] is optional - if provided, only stops if it matches the active alarm
  Future<void> stopAlarm({int? alarmId}) async {
    await NativeAlarmService.stopAlarmService(alarmId: alarmId);
  }

  /// Dispose - NO-OP since we don't manage resources anymore
  void dispose() {
    // NO-OP - resources managed by native service
  }
}
