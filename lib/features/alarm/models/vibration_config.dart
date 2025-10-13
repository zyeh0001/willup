import 'package:freezed_annotation/freezed_annotation.dart';

part 'vibration_config.freezed.dart';
part 'vibration_config.g.dart';

@freezed
abstract class VibrationConfig with _$VibrationConfig {
  const factory VibrationConfig({
    required bool enabled,
    @Default([600, 300])
    List<int> patternMs, // Vibration pattern (on/off in ms)
    @Default(1.0) double intensity, // 0.0-1.0
  }) = _VibrationConfig;

  factory VibrationConfig.fromJson(Map<String, dynamic> json) =>
      _$VibrationConfigFromJson(json);
}
