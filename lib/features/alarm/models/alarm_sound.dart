import 'package:freezed_annotation/freezed_annotation.dart';

part 'alarm_sound.freezed.dart';
part 'alarm_sound.g.dart';

@freezed
abstract class AlarmSound with _$AlarmSound {
  const factory AlarmSound.systemRingtone({
    required String ringtoneId, // Platform-specific ringtone identifier
    @Default(true) bool loop,
  }) = SystemRingtone;

  const factory AlarmSound.appAsset({
    required String assetPath, // Asset path in app bundle
    @Default(true) bool loop,
  }) = AppAsset;

  const factory AlarmSound.fileUri({
    required String uri, // Local file URI from user's device
    @Default(true) bool loop,
  }) = FileUri;

  factory AlarmSound.fromJson(Map<String, dynamic> json) =>
      _$AlarmSoundFromJson(json);
}
