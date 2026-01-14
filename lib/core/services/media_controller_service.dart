import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Service for controlling external media playback
///
/// Provides platform-specific functionality to stop media playing
/// in other apps (Spotify, YouTube, Netflix, etc.) when sleep timer completes.
///
/// Android: Uses MediaSessionManager to enumerate and stop active media sessions
/// iOS: Uses MPRemoteCommandCenter to send stop commands
/// Other platforms: Unsupported
abstract class MediaControllerService {
  /// Attempts to stop all external media playback
  ///
  /// Returns true if stop command was successfully sent to at least one media session
  /// Returns false if no media sessions found, command failed, or platform unsupported
  Future<bool> stopAllMedia();

  /// Attempts to pause external media playback without fully stopping the session.
  Future<bool> pauseAllMedia();

  /// Attempts to resume/play external media that was paused via [pauseAllMedia].
  Future<bool> resumeAllMedia();

  /// Checks if media control is available on this platform
  ///
  /// Returns true on Android and iOS
  /// Returns false on all other platforms
  bool get isSupported;

  /// Factory constructor that returns platform-specific implementation
  factory MediaControllerService() {
    if (Platform.isAndroid) {
      return _AndroidMediaControllerService();
    } else if (Platform.isIOS) {
      return _IOSMediaControllerService();
    } else {
      return _UnsupportedMediaControllerService();
    }
  }

  /// Checks if notification listener permission is granted (Android only)
  Future<bool> hasNotificationPermission() => Future.value(isSupported);

  /// Opens notification listener permission settings (Android only)
  Future<void> openNotificationPermissionSettings() async {}
}

/// Android implementation using MediaSessionManager
class _AndroidMediaControllerService implements MediaControllerService {
  static const _channel = MethodChannel('com.willup.app/media_control');

  @override
  bool get isSupported => true;

  @override
  Future<bool> stopAllMedia() async {
    try {
      final result = await _channel.invokeMethod<bool>('stopAllMedia');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Failed to stop external media on Android: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Unexpected error stopping external media: $e');
      return false;
    }
  }

  @override
  Future<bool> pauseAllMedia() async {
    try {
      final result = await _channel.invokeMethod<bool>('pauseAllMedia');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Failed to pause external media on Android: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Unexpected error pausing external media: $e');
      return false;
    }
  }

  @override
  Future<bool> resumeAllMedia() async {
    try {
      final result = await _channel.invokeMethod<bool>('resumeAllMedia');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Failed to resume external media on Android: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Unexpected error resuming external media: $e');
      return false;
    }
  }

  @override
  Future<bool> hasNotificationPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'hasNotificationListenerPermission',
      );
      return result ?? false;
    } catch (e) {
      debugPrint('Error checking notification listener permission: $e');
      return false;
    }
  }

  @override
  Future<void> openNotificationPermissionSettings() async {
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (e) {
      debugPrint('Error opening notification listener settings: $e');
    }
  }
}

/// iOS implementation using MPRemoteCommandCenter
class _IOSMediaControllerService implements MediaControllerService {
  static const _channel = MethodChannel('com.willup.app/media_control');

  @override
  bool get isSupported => true;

  @override
  Future<bool> stopAllMedia() async {
    try {
      final result = await _channel.invokeMethod<bool>('stopAllMedia');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Failed to stop external media on iOS: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Unexpected error stopping external media: $e');
      return false;
    }
  }

  @override
  Future<bool> pauseAllMedia() async {
    try {
      final result = await _channel.invokeMethod<bool>('pauseAllMedia');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Failed to pause external media on iOS: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Unexpected error pausing external media: $e');
      return false;
    }
  }

  @override
  Future<bool> resumeAllMedia() async {
    try {
      final result = await _channel.invokeMethod<bool>('resumeAllMedia');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Failed to resume external media on iOS: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Unexpected error resuming external media: $e');
      return false;
    }
  }

  @override
  Future<bool> hasNotificationPermission() async => true;

  @override
  Future<void> openNotificationPermissionSettings() async {}
}

/// Unsupported platform implementation (Web, Desktop)
class _UnsupportedMediaControllerService implements MediaControllerService {
  @override
  bool get isSupported => false;

  @override
  Future<bool> stopAllMedia() async {
    debugPrint('Media control is not supported on this platform');
    return false;
  }

  @override
  Future<bool> pauseAllMedia() async => false;

  @override
  Future<bool> resumeAllMedia() async => false;

  @override
  Future<bool> hasNotificationPermission() async => false;

  @override
  Future<void> openNotificationPermissionSettings() async {}
}
