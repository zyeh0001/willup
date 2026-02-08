import 'dart:async';

import 'package:timezone/timezone.dart' as tz;
import 'package:willup/core/services/mode_schedule_native_service.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_display_formatter.dart';

class ModeScheduleCoordinator {
  ModeScheduleCoordinator._();

  static final ModeScheduleCoordinator instance = ModeScheduleCoordinator._();

  Future<void> syncMode(Mode mode) async {
    await cancel(mode.id);

    final schedule = mode.schedule;
    if (!schedule.enabled || !schedule.hasSelectedDays) {
      return;
    }

    final nextStart = _nextOccurrence(mode);
    if (nextStart == null) {
      return;
    }

    final baseDays = schedule.daily || schedule.days.isEmpty
        ? List<int>.generate(7, (index) => index)
        : schedule.days;

    await ModeScheduleNativeService.schedule(
      modeId: mode.id,
      triggerAtMillis: nextStart.millisecondsSinceEpoch,
      modeName: mode.name,
      body: buildModeConfirmationBody(mode),
      hour: schedule.time.hour24,
      minute: schedule.time.minute,
      days: baseDays,
      daily: schedule.daily || schedule.days.isEmpty,
    );
  }

  Future<void> cancel(String modeId) async {
    await ModeScheduleNativeService.cancel(modeId);
  }

  Future<void> dispose() async {}

  DateTime? _nextOccurrence(Mode mode) {
    final schedule = mode.schedule;
    if (!schedule.enabled) {
      return null;
    }

    final location = tz.local;
    final now = tz.TZDateTime.now(location);
    final hour = schedule.time.hour24;
    final minute = schedule.time.minute;
    final baseDays = schedule.daily || schedule.days.isEmpty
        ? List<int>.generate(7, (index) => index)
        : schedule.days;

    for (var offset = 0; offset < 7; offset++) {
      final candidate = tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      ).add(Duration(days: offset));
      final weekday = candidate.weekday % 7; // Sunday -> 0
      if (!baseDays.contains(weekday)) {
        continue;
      }
      if (candidate.isBefore(now)) {
        continue;
      }
      return candidate;
    }
    return null;
  }
}
