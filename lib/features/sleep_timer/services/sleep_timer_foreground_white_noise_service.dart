import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';

/// Controls Android foreground service playback for sleep timer white noise.
///
/// Falls back to no-op on non-Android platforms.
class SleepTimerForegroundWhiteNoiseService {
  const SleepTimerForegroundWhiteNoiseService._();

  static const MethodChannel _channel = MethodChannel(
    'com.willup.app/sleep_timer_white_noise',
  );

  /// Starts foreground white noise playback (Android only).
  ///
  /// Returns true if a start request was sent.
  static Future<bool> start(AlarmSound sound, double volume) async {
    if (!Platform.isAndroid) return false;

    try {
      return await sound.when(
        systemRingtone: (_, __) async => false,
        fileUri: (_, __) async => false,
        appAsset: (assetPath, __) async {
          await _channel.invokeMethod<void>('startWhiteNoise', {
            'assetPath': assetPath,
            'volume': volume,
          });
          return true;
        },
      );
    } catch (e) {
      debugPrint('Failed to start foreground white noise: $e');
      return false;
    }
  }

  /// Stops foreground white noise playback (Android only).
  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stopWhiteNoise');
    } catch (e) {
      debugPrint('Failed to stop foreground white noise: $e');
    }
  }
}
