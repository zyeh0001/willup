import 'package:flutter/services.dart';

/// Service to control vibration from Flutter side
class VibrationService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.willup/alarm',
  );

  /// Stop vibration (called when alarm is dismissed)
  static Future<void> stopVibration() async {
    try {
      await _channel.invokeMethod('stopVibration');
    } catch (e) {
      // Silently fail if platform doesn't support
    }
  }
}
