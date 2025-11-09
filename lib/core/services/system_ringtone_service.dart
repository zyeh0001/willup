import 'dart:developer' as developer;

import 'package:flutter/services.dart';

/// Service to fetch system alarm ringtones using platform channels
class SystemRingtoneService {
  static const MethodChannel _channel = MethodChannel('com.willup/alarm_tones');

  /// Fetch available alarm ringtones from the system
  /// Returns a list of ringtones with title and URI
  static Future<List<SystemAlarmTone>> getSystemAlarmTones() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getAlarmTones',
      );

      if (result == null) {
        return [];
      }

      return result
          .map((tone) {
            final map = tone as Map<dynamic, dynamic>;
            return SystemAlarmTone(
              title: map['title'] as String? ?? 'Unknown',
              uri: map['uri'] as String? ?? '',
            );
          })
          .where((tone) => tone.uri.isNotEmpty)
          .toList();
    } on PlatformException catch (e) {
      // Platform method not implemented or error occurred
      developer.log(
        'Error fetching system alarm tones: ${e.message}',
        name: 'SystemRingtoneService',
        error: e,
      );
      return [];
    }
  }

  /// Play a system ringtone by URI for preview
  static Future<void> playRingtone(String uri) async {
    try {
      await _channel.invokeMethod('playRingtone', {'uri': uri});
    } on PlatformException catch (e) {
      developer.log(
        'Error playing ringtone: ${e.message}',
        name: 'SystemRingtoneService',
        error: e,
      );
    }
  }

  /// Stop currently playing ringtone
  static Future<void> stopRingtone() async {
    try {
      await _channel.invokeMethod('stopRingtone');
    } on PlatformException catch (e) {
      developer.log(
        'Error stopping ringtone: ${e.message}',
        name: 'SystemRingtoneService',
        error: e,
      );
    }
  }
}

/// Model for system alarm tone
class SystemAlarmTone {
  const SystemAlarmTone({required this.title, required this.uri});

  final String title;
  final String uri;

  @override
  String toString() => 'SystemAlarmTone(title: $title, uri: $uri)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemAlarmTone &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          uri == other.uri;

  @override
  int get hashCode => title.hashCode ^ uri.hashCode;
}
