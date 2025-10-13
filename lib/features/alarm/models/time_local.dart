import 'package:freezed_annotation/freezed_annotation.dart';

part 'time_local.freezed.dart';
part 'time_local.g.dart';

@freezed
abstract class TimeLocal with _$TimeLocal {
  const TimeLocal._();

  const factory TimeLocal({
    required int hour, // 0-23
    required int minute, // 0-59
  }) = _TimeLocal;

  factory TimeLocal.fromJson(Map<String, dynamic> json) =>
      _$TimeLocalFromJson(json);

  /// Get hour in 24-hour format
  int get hour24 => hour;

  /// Format time for display (uses device system settings)
  String format() {
    // Simple 12-hour format for now (can be enhanced to use device settings)
    final period = hour < 12 ? 'AM' : 'PM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }
}
