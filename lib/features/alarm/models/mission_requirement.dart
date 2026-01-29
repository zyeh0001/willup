import 'package:freezed_annotation/freezed_annotation.dart';

part 'mission_requirement.freezed.dart';
part 'mission_requirement.g.dart';

/// Shape types available for the Perfect Shape Mission
enum ShapeType { circle, triangle, square }

@freezed
abstract class MissionRequirement with _$MissionRequirement {
  const factory MissionRequirement.selfie({
    @Default(true) bool requireMirror, // Must be mirror selfie
    @Default(0.7) double successThreshold, // AI validation threshold (stubbed)
    @Default(30) int inactivityTimeoutSeconds, // 30s timeout
    @Default(8)
    int
    skipAfterAttempts, // Number of failed attempts before skip button appears
    @Default(false) bool disableSkip, // If true, skip button never appears
  }) = SelfieMission;

  const factory MissionRequirement.shape({
    @Default([ShapeType.circle, ShapeType.triangle, ShapeType.square])
    List<ShapeType> eligibleShapes, // Shapes user can be asked to draw
    @Default(0.7)
    double passingScore, // Accuracy threshold (0.6, 0.7, 0.8, 0.9)
    @Default(30) int inactivityTimeoutSeconds, // 30s timeout
    @Default(8)
    int
    skipAfterAttempts, // Number of failed attempts before skip button appears
    @Default(false) bool disableSkip, // If true, skip button never appears
  }) = ShapeMission;

  const factory MissionRequirement.shake({
    @Default(50) int targetCount, // Number of shakes required
    @Default(30) int inactivityTimeoutSeconds,
    @Default(1.6) double sensitivity, // Shake detection sensitivity
  }) = ShakeMission;

  factory MissionRequirement.fromJson(Map<String, dynamic> json) =>
      _$MissionRequirementFromJson(json);
}
