import 'package:freezed_annotation/freezed_annotation.dart';

part 'recurrence_rule.freezed.dart';
part 'recurrence_rule.g.dart';

/// Weekday constants (0=Sun, 1=Mon, ..., 6=Sat)
enum Weekday {
  sunday(0),
  monday(1),
  tuesday(2),
  wednesday(3),
  thursday(4),
  friday(5),
  saturday(6);

  final int value;
  const Weekday(this.value);

  static Weekday fromValue(int value) {
    return Weekday.values.firstWhere((day) => day.value == value);
  }
}

@freezed
abstract class RecurrenceRule with _$RecurrenceRule {
  const factory RecurrenceRule.oneTime({
    required DateTime dateLocal, // Specific date for one-time alarm
  }) = OneTimeRecurrence;

  const factory RecurrenceRule.weekly({
    required Set<int> days, // 0=Sun, 1=Mon, ..., 6=Sat
  }) = WeeklyRecurrence;

  factory RecurrenceRule.fromJson(Map<String, dynamic> json) =>
      _$RecurrenceRuleFromJson(json);
}
