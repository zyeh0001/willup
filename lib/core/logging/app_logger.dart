import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Centralized logging utility for the WillUp app.
/// All logging calls are automatically gated by kDebugMode to prevent
/// sensitive information from leaking in production builds.
class AppLogger {
  AppLogger._();

  /// Log an informational message.
  /// Only logs in debug mode.
  static void info(String message, {String? feature}) {
    if (kDebugMode) {
      developer.log(message, name: feature ?? 'WillUp');
    }
  }

  /// Log a debug message with optional feature context.
  /// Only logs in debug mode.
  static void debug(String message, {String? feature}) {
    if (kDebugMode) {
      debugPrint('${feature != null ? '[$feature] ' : ''}$message');
    }
  }

  /// Log a warning message.
  /// Only logs in debug mode.
  static void warning(String message, {String? feature}) {
    if (kDebugMode) {
      developer.log('⚠️ $message', name: feature ?? 'WillUp');
    }
  }

  /// Log an error with optional error object and stack trace.
  /// Only logs in debug mode.
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? feature,
  }) {
    if (kDebugMode) {
      developer.log(
        '❌ $message',
        name: feature ?? 'WillUp',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Log navigation events.
  /// Only logs in debug mode.
  static void navigation(String message) {
    if (kDebugMode) {
      developer.log(message, name: 'Navigation');
    }
  }

  /// Log alarm-related events.
  /// Only logs in debug mode.
  static void alarm(String message) {
    if (kDebugMode) {
      developer.log(message, name: 'AlarmFlow');
    }
  }

  /// Log mission-related events.
  /// Only logs in debug mode.
  static void mission(String message) {
    if (kDebugMode) {
      debugPrint('🎯 $message');
    }
  }

  /// Log mode session events.
  /// Only logs in debug mode.
  static void mode(String message) {
    if (kDebugMode) {
      developer.log(message, name: 'ModeSession');
    }
  }

  /// Log camera/photo events.
  /// Only logs in debug mode.
  static void camera(String message) {
    if (kDebugMode) {
      debugPrint('📸 $message');
    }
  }

  /// Log timer/timeout events.
  /// Only logs in debug mode.
  static void timer(String message) {
    if (kDebugMode) {
      debugPrint('⏰ $message');
    }
  }
}
