import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

class ModeScheduleNativeService {
  static const MethodChannel _channel = MethodChannel(
    'com.willup.app/mode_schedule',
  );

  static Future<void> schedule({
    required String modeId,
    required int triggerAtMillis,
    required String modeName,
    required String body,
    required int hour,
    required int minute,
    required List<int> days,
    required bool daily,
  }) async {
    if (!Platform.isAndroid) {
      return;
    }
    await _channel.invokeMethod('scheduleConfirmation', {
      'modeId': modeId,
      'triggerAtMillis': triggerAtMillis,
      'modeName': modeName,
      'body': body,
      'hour': hour,
      'minute': minute,
      'days': days,
      'daily': daily,
    });
  }

  static Future<void> cancel(String modeId) async {
    if (!Platform.isAndroid) {
      return;
    }
    await _channel.invokeMethod('cancelConfirmation', {'modeId': modeId});
  }

  static Future<void> dismissNotification(String modeId) async {
    if (!Platform.isAndroid) {
      return;
    }
    await _channel.invokeMethod(
      'dismissConfirmationNotification',
      {'modeId': modeId},
    );
  }
}
