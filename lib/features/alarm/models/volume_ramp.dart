import 'package:freezed_annotation/freezed_annotation.dart';

part 'volume_ramp.freezed.dart';
part 'volume_ramp.g.dart';

@freezed
abstract class VolumeRamp with _$VolumeRamp {
  const factory VolumeRamp({
    required bool enabled,
    @Default(0.2) double startVolume, // 0.0-1.0
    @Default(1.0) double maxVolume, // 0.0-1.0
    @Default(30) int durationSeconds, // Ramp duration
  }) = _VolumeRamp;

  factory VolumeRamp.fromJson(Map<String, dynamic> json) =>
      _$VolumeRampFromJson(json);
}
