import 'package:freezed_annotation/freezed_annotation.dart';

part 'snooze_config.freezed.dart';
part 'snooze_config.g.dart';

@freezed
abstract class SnoozeConfig with _$SnoozeConfig {
  const factory SnoozeConfig({
    required bool enabled,
    @Default(5)
    int intervalMinutes, // Minutes between snoozes (1, 5, 10, 15, 30)
    @Default(3) int maxCount, // Max snoozes allowed (1-5)
  }) = _SnoozeConfig;

  factory SnoozeConfig.fromJson(Map<String, dynamic> json) =>
      _$SnoozeConfigFromJson(json);
}
