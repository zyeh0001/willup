import 'blocked_target.dart';

enum BlockSurface { fullScreen, splitScreen, popUp, webView }

BlockSurface blockSurfaceFromString(String? value) {
  switch (value) {
    case 'splitScreen':
      return BlockSurface.splitScreen;
    case 'popUp':
      return BlockSurface.popUp;
    case 'webView':
      return BlockSurface.webView;
    case 'fullScreen':
    default:
      return BlockSurface.fullScreen;
  }
}

String blockSurfaceToString(BlockSurface surface) {
  switch (surface) {
    case BlockSurface.fullScreen:
      return 'fullScreen';
    case BlockSurface.splitScreen:
      return 'splitScreen';
    case BlockSurface.popUp:
      return 'popUp';
    case BlockSurface.webView:
      return 'webView';
  }
}

enum BlockResult { redirected, bypassed, error }

BlockResult blockResultFromString(String? value) {
  switch (value) {
    case 'bypassed':
      return BlockResult.bypassed;
    case 'error':
      return BlockResult.error;
    case 'redirected':
    default:
      return BlockResult.redirected;
  }
}

String blockResultToString(BlockResult result) {
  switch (result) {
    case BlockResult.redirected:
      return 'redirected';
    case BlockResult.bypassed:
      return 'bypassed';
    case BlockResult.error:
      return 'error';
  }
}

class BlockAttemptLog {
  const BlockAttemptLog({
    required this.id,
    required this.modeId,
    required this.targetId,
    required this.targetType,
    required this.timestamp,
    required this.surface,
    required this.result,
  });

  final String id;
  final String modeId;
  final String targetId;
  final BlockedTargetType targetType;
  final DateTime timestamp;
  final BlockSurface surface;
  final BlockResult result;

  BlockAttemptLog copyWith({
    String? id,
    String? modeId,
    String? targetId,
    BlockedTargetType? targetType,
    DateTime? timestamp,
    BlockSurface? surface,
    BlockResult? result,
  }) {
    return BlockAttemptLog(
      id: id ?? this.id,
      modeId: modeId ?? this.modeId,
      targetId: targetId ?? this.targetId,
      targetType: targetType ?? this.targetType,
      timestamp: timestamp ?? this.timestamp,
      surface: surface ?? this.surface,
      result: result ?? this.result,
    );
  }

  factory BlockAttemptLog.fromJson(Map<String, dynamic> json) {
    return BlockAttemptLog(
      id: json['id'] as String,
      modeId: json['modeId'] as String,
      targetId: json['targetId'] as String,
      targetType: blockedTargetTypeFromString(json['targetType'] as String?),
      timestamp: DateTime.parse(json['timestamp'] as String),
      surface: blockSurfaceFromString(json['surface'] as String?),
      result: blockResultFromString(json['result'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'modeId': modeId,
    'targetId': targetId,
    'targetType': blockedTargetTypeToString(targetType),
    'timestamp': timestamp.toIso8601String(),
    'surface': blockSurfaceToString(surface),
    'result': blockResultToString(result),
  };
}
