import 'package:freezed_annotation/freezed_annotation.dart';

part 'mission_requirement.freezed.dart';
part 'mission_requirement.g.dart';

@freezed
abstract class MissionRequirement with _$MissionRequirement {
  const factory MissionRequirement.selfie({
    @Default(true) bool requireMirror, // Must be mirror selfie
    @Default(0.7) double successThreshold, // AI validation threshold (stubbed)
    @Default(30) int inactivityTimeoutSeconds, // 30s timeout
  }) = SelfieMission;

  const factory MissionRequirement.voice({
    @Default(0.7) double similarityThreshold, // Speech-to-text match threshold
    @Default(30) int inactivityTimeoutSeconds,
    @Default('en') String locale, // Language code
    @Default([]) List<String> candidateSentences, // Pool of sentences
  }) = VoiceMission;

  const factory MissionRequirement.shake({
    @Default(50) int targetCount, // Number of shakes required
    @Default(30) int inactivityTimeoutSeconds,
    @Default(2.5) double sensitivity, // Shake detection sensitivity
  }) = ShakeMission;

  factory MissionRequirement.fromJson(Map<String, dynamic> json) =>
      _$MissionRequirementFromJson(json);
}
