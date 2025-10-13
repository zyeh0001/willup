import 'package:freezed_annotation/freezed_annotation.dart';

part 'mission_progress.freezed.dart';
part 'mission_progress.g.dart';

@freezed
abstract class MissionProgress with _$MissionProgress {
  const factory MissionProgress.selfie({
    required bool started,
    required bool completed,
    DateTime? startedAt,
    DateTime? completedAt,
    String? failureReason,
  }) = SelfieProgress;

  const factory MissionProgress.voice({
    required bool started,
    required bool completed,
    DateTime? startedAt,
    DateTime? completedAt,
    double? lastSimilarity,
    String? recordedText,
  }) = VoiceProgress;

  const factory MissionProgress.shake({
    required bool started,
    required bool completed,
    DateTime? startedAt,
    DateTime? completedAt,
    @Default(0) int currentCount,
  }) = ShakeProgress;

  factory MissionProgress.fromJson(Map<String, dynamic> json) =>
      _$MissionProgressFromJson(json);
}
