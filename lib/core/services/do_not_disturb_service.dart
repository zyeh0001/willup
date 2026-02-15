import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Exception thrown when DND access is not granted.
class DoNotDisturbAccessDeniedException implements Exception {
  const DoNotDisturbAccessDeniedException([this.message]);
  final String? message;

  @override
  String toString() =>
      message ?? 'Notification policy access is not granted';
}

class DoNotDisturbState {
  const DoNotDisturbState({
    required this.supported,
    required this.accessGranted,
    required this.enabled,
    required this.interruptionFilter,
  });

  final bool supported;
  final bool accessGranted;
  final bool enabled;
  final int interruptionFilter;

  factory DoNotDisturbState.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) {
      return const DoNotDisturbState(
        supported: false,
        accessGranted: false,
        enabled: false,
        interruptionFilter: kInterruptionFilterAll,
      );
    }
    return DoNotDisturbState(
      supported: map['supported'] as bool? ?? true,
      accessGranted: map['accessGranted'] as bool? ?? false,
      enabled: map['enabled'] as bool? ?? false,
      interruptionFilter:
          map['interruptionFilter'] as int? ?? kInterruptionFilterAll,
    );
  }
}

const int kInterruptionFilterUnknown = 0;
const int kInterruptionFilterAll = 1;
const int kInterruptionFilterPriority = 2;
const int kInterruptionFilterNone = 3;
const int kInterruptionFilterAlarms = 4;

class DoNotDisturbService {
  DoNotDisturbService._();

  static final DoNotDisturbService instance = DoNotDisturbService._();

  static const MethodChannel _channel = MethodChannel(
    'com.willup/do_not_disturb',
  );

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<DoNotDisturbState> getState() async {
    if (!_supported) {
      return const DoNotDisturbState(
        supported: false,
        accessGranted: false,
        enabled: false,
        interruptionFilter: kInterruptionFilterAll,
      );
    }
    try {
      final Map<dynamic, dynamic>? raw = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('getState');
      return DoNotDisturbState.fromMap(raw);
    } on MissingPluginException {
      return const DoNotDisturbState(
        supported: false,
        accessGranted: false,
        enabled: false,
        interruptionFilter: kInterruptionFilterAll,
      );
    }
  }

  Future<DoNotDisturbState> setEnabled(bool enabled) async {
    if (!_supported) {
      return getState();
    }
    try {
      final Map<dynamic, dynamic>? raw = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('setEnabled', <String, dynamic>{
            'enabled': enabled,
          });
      return DoNotDisturbState.fromMap(raw);
    } on MissingPluginException {
      return getState();
    } on PlatformException catch (e) {
      debugPrint('DoNotDisturbService.setEnabled failed: ${e.message}');
      // Return current state on error - caller can check accessGranted
      return getState();
    }
  }

  Future<DoNotDisturbState> setInterruptionFilter(int filter) async {
    if (!_supported) {
      return getState();
    }
    try {
      final Map<dynamic, dynamic>? raw = await _channel
          .invokeMethod<Map<dynamic, dynamic>>(
            'setInterruptionFilter',
            <String, dynamic>{'filter': filter},
          );
      return DoNotDisturbState.fromMap(raw);
    } on MissingPluginException {
      return getState();
    } on PlatformException catch (e) {
      debugPrint('DoNotDisturbService.setInterruptionFilter failed: ${e.message}');
      // Return current state on error - caller can check accessGranted
      return getState();
    }
  }

  Future<void> openSettings() async {
    if (!_supported) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('openSettings');
    } on MissingPluginException {
      // Ignore when plugin is not available.
    }
  }
}
