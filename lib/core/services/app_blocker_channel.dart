import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/installed_app.dart';
import 'package:willup/features/modes/domain/installed_app_event.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';

const String _methodChannelName = 'com.willup.app_blocker/service';
const String _eventChannelName = 'com.willup.app_blocker/service/events';
const String _appsEventChannelName = 'com.willup.app_blocker/apps/events';

class AppBlockerChannel {
  AppBlockerChannel({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
    EventChannel? appsEventChannel,
    Uuid? uuid,
  }) : _methodChannel =
           methodChannel ?? const MethodChannel(_methodChannelName),
       _eventChannel = eventChannel ?? const EventChannel(_eventChannelName),
       _appsEventChannel =
           appsEventChannel ?? const EventChannel(_appsEventChannelName),
       _uuid = uuid ?? const Uuid() {
    _ensureMethodHandler();
  }

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  final EventChannel _appsEventChannel;
  final Uuid _uuid;
  Stream<BlockAttemptLog>? _blockEventStream;
  Stream<AppInventoryEvent>? _appInventoryStream;
  static StreamController<String?>? _sessionStoppedController;
  static bool _handlerInitialized = false;

  void _ensureMethodHandler() {
    _sessionStoppedController ??= StreamController<String?>.broadcast(
      sync: true,
      onCancel: () {
        scheduleMicrotask(() {
          if (_sessionStoppedController?.hasListener ?? false) {
            return;
          }
          _sessionStoppedController?.close();
          _sessionStoppedController = null;
          _handlerInitialized = false;
        });
      },
    );
    if (_handlerInitialized) {
      return;
    }
    _handlerInitialized = true;
    _methodChannel.setMethodCallHandler((MethodCall call) async {
      switch (call.method) {
        case 'sessionStopped':
          String? modeId;
          final dynamic args = call.arguments;
          if (args is Map) {
            modeId = args['modeId']?.toString();
          } else if (args is String) {
            modeId = args.isEmpty ? null : args;
          }
          _sessionStoppedController?.add(modeId);
          break;
        default:
          break;
      }
    });
  }

  Stream<BlockAttemptLog> blockEvents() {
    _ensureMethodHandler();
    _blockEventStream ??= _eventChannel
        .receiveBroadcastStream()
        .where((dynamic event) => event is Map)
        .map<BlockAttemptLog?>((dynamic event) => _parseBlockEvent(event))
        .where((event) => event != null)
        .cast<BlockAttemptLog>()
        .asBroadcastStream();
    return _blockEventStream!;
  }

  Stream<AppInventoryEvent> appInventoryEvents() {
    _ensureMethodHandler();
    _appInventoryStream ??= _appsEventChannel
        .receiveBroadcastStream()
        .where((dynamic event) => event is Map)
        .map<AppInventoryEvent?>(
          (dynamic event) => AppInventoryEvent.fromJson(
            Map<String, dynamic>.from(event as Map),
          ),
        )
        .where((event) => event != null && event.packageName.isNotEmpty)
        .cast<AppInventoryEvent>()
        .asBroadcastStream();
    return _appInventoryStream!;
  }

  Future<PermissionSnapshot> initializeSession({
    required String modeId,
    required AppBlockerSettings settings,
    required bool strictMode,
    String? modeName,
  }) async {
    _ensureMethodHandler();
    final response =
        await _invokeMapMethod('initializeService', <String, dynamic>{
          'modeId': modeId,
          'targets': settings.blockedTargets
              .map((BlockedTarget target) => target.toJson())
              .toList(),
          'strict': strictMode,
          if (modeName != null) 'modeName': modeName,
        });

    final Map<String, dynamic>? granted = _asStringKeyedMap(
      response['granted'],
    );
    return PermissionSnapshot.fromJson(
      granted,
    ).copyWith(lastPromptTimestamp: DateTime.now());
  }

  Future<void> updateTargets(List<BlockedTarget> targets) async {
    await _invokeMapMethod('updateTargets', <String, dynamic>{
      'targets': targets
          .map((BlockedTarget target) => target.toJson())
          .toList(),
    });
  }

  Future<void> stopSession(String modeId) async {
    _ensureMethodHandler();
    await _invokeMapMethod('stopService', <String, dynamic>{'modeId': modeId});
  }

  Future<void> startForegroundNotification({
    required String modeId,
    String? modeName,
    bool strictMode = false,
  }) async {
    _ensureMethodHandler();
    await _invokeMapMethod('startForegroundNotification', <String, dynamic>{
      'modeId': modeId,
      if (modeName != null) 'modeName': modeName,
      'strictMode': strictMode,
    });
  }

  Future<void> stopForegroundNotification({String? modeId}) async {
    _ensureMethodHandler();
    await _invokeMapMethod('stopForegroundNotification', <String, dynamic>{
      if (modeId != null) 'modeId': modeId,
    });
  }

  Future<PermissionSnapshot> checkPermissions() async {
    _ensureMethodHandler();
    final Map<String, dynamic> response = await _invokeMapMethod(
      'checkPermissions',
      <String, dynamic>{},
    );
    final Map<String, dynamic>? granted = _asStringKeyedMap(
      response['granted'],
    );
    return PermissionSnapshot.fromJson(
      granted,
    ).copyWith(lastPromptTimestamp: DateTime.now());
  }

  Future<List<InstalledApp>> listInstalledApps({
    bool includeSystemApps = false,
  }) async {
    _ensureMethodHandler();
    final Map<String, dynamic> response = await _invokeMapMethod(
      'listInstalledApps',
      <String, dynamic>{'includeSystemApps': includeSystemApps},
    );
    final List<dynamic> rawApps =
        response['apps'] as List<dynamic>? ?? const <dynamic>[];
    return rawApps
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (Map<dynamic, dynamic> raw) => InstalledApp.fromJson(
            Map<String, dynamic>.from(
              raw.map(
                (dynamic key, dynamic value) => MapEntry(key.toString(), value),
              ),
            ),
          ),
        )
        .toList();
  }

  Future<PermissionRequestResult> requestPermissions(
    List<String> permissions,
  ) async {
    _ensureMethodHandler();
    final response = await _invokeMapMethod(
      'requestPermissions',
      <String, dynamic>{'permissions': permissions},
    );

    final List<dynamic> missingRaw =
        response['missing'] as List<dynamic>? ?? const <dynamic>[];
    final List<String> missing = missingRaw
        .map((dynamic value) => value.toString())
        .toList();

    final PermissionSnapshot refreshed = (await checkPermissions()).copyWith(
      lastPromptTimestamp: DateTime.now(),
    );

    return PermissionRequestResult(snapshot: refreshed, missing: missing);
  }

  Future<void> setDebugLoggingEnabled(bool enabled) async {
    _ensureMethodHandler();
    await _invokeMapMethod('setDebugLoggingEnabled', <String, dynamic>{
      'enabled': enabled,
    });
  }

  Stream<String?> sessionStoppedEvents() {
    _ensureMethodHandler();
    return _sessionStoppedController!.stream;
  }

  Future<Map<String, dynamic>> _invokeMapMethod(
    String method,
    Map<String, dynamic> arguments,
  ) async {
    final Map<String, dynamic>? response = await _methodChannel
        .invokeMapMethod<String, dynamic>(
          method,
          jsonDecode(jsonEncode(arguments)) as Map<String, dynamic>,
        );

    final Map<String, dynamic> normalized = response ?? <String, dynamic>{};
    final String status = normalized['status'] as String? ?? 'ok';
    if (status != 'ok') {
      throw AppBlockerChannelException(
        method: method,
        code: normalized['errorCode'] as String?,
        message: normalized['message'] as String? ?? 'Unknown error',
      );
    }
    return normalized;
  }

  BlockAttemptLog? _parseBlockEvent(dynamic event) {
    if (event is! Map) {
      return null;
    }

    final String targetId = event['targetId'] as String? ?? '';
    if (targetId.isEmpty) {
      return null;
    }

    final String modeId = event['modeId'] as String? ?? '';
    final BlockedTargetType targetType = blockedTargetTypeFromString(
      event['targetType'] as String?,
    );
    final BlockSurface surface = blockSurfaceFromString(
      event['surface'] as String?,
    );
    final DateTime timestamp = event['timestamp'] == null
        ? DateTime.now()
        : DateTime.tryParse(event['timestamp'] as String) ?? DateTime.now();

    return BlockAttemptLog(
      id: _uuid.v4(),
      modeId: modeId,
      targetId: targetId,
      targetType: targetType,
      timestamp: timestamp,
      surface: surface,
      result: BlockResult.redirected,
    );
  }
}

class PermissionRequestResult {
  const PermissionRequestResult({
    required this.snapshot,
    required this.missing,
  });

  final PermissionSnapshot snapshot;
  final List<String> missing;
}

class AppBlockerChannelException implements Exception {
  AppBlockerChannelException({
    required this.method,
    required this.message,
    this.code,
  });

  final String method;
  final String message;
  final String? code;

  @override
  String toString() =>
      'AppBlockerChannelException(method: $method, code: $code, message: $message)';
}

Map<String, dynamic>? _asStringKeyedMap(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is Map) {
    return value.map(
      (dynamic key, dynamic value) => MapEntry(key.toString(), value),
    );
  }
  throw ArgumentError.value(
    value,
    'value',
    'Expected a map that can be converted to Map<String, dynamic>',
  );
}
