import 'dart:io';

import 'package:flutter/services.dart';

/// Service to control vibration from Flutter side
class VibrationService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.willup/alarm',
  );

  /// Trigger a short mission vibration pulse (Android only)
  static Future<void> triggerMissionVibration({int durationMs = 80}) async {
    if (!Platform.isAndroid) return;

    try {
      await _channel.invokeMethod('triggerMissionVibration', {
        'durationMs': durationMs,
      });
    } catch (e) {
      // Ignore failures on devices without vibration support
    }
  }

  /// Stop vibration (called when alarm is dismissed)
  static Future<void> stopVibration() async {
    try {
      await _channel.invokeMethod('stopVibration');
    } catch (e) {
      // Silently fail if platform doesn't support
    }
  }
}
