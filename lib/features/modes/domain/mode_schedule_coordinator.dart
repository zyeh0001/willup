import 'dart:async';

import 'package:flutter/foundation.dart';

import 'app_blocker_session_manager.dart';
import 'mode.dart';

class ModeScheduleCoordinator {
  ModeScheduleCoordinator._();

  static final ModeScheduleCoordinator instance = ModeScheduleCoordinator._();

  final Map<String, Timer> _startTimers = <String, Timer>{};
  final Map<String, Timer> _stopTimers = <String, Timer>{};
  final AppBlockerSessionManager _sessionManager = AppBlockerSessionManager();

  Future<void> syncMode(Mode mode) async {
    _startTimers.remove(mode.id)?.cancel();
    _stopTimers.remove(mode.id)?.cancel();

    if (!mode.schedule.enabled || !mode.appBlocker.enabled) {
      return;
    }
    if (mode.appBlocker.blockedTargets.isEmpty) {
      return;
    }

    final nextStart = _nextOccurrence(mode);
    if (nextStart == null) {
      return;
    }

    final delay = nextStart.difference(DateTime.now());
    final startDelay = delay.isNegative ? Duration.zero : delay;
    _startTimers[mode.id] = Timer(startDelay, () => _handleStart(mode));
  }

  Future<void> cancel(String modeId) async {
    _startTimers.remove(modeId)?.cancel();
    _stopTimers.remove(modeId)?.cancel();
    await _sessionManager.stopSession(modeId);
  }

  Future<void> dispose() async {
    for (final timer in _startTimers.values) {
      timer.cancel();
    }
    for (final timer in _stopTimers.values) {
      timer.cancel();
    }
    _startTimers.clear();
    _stopTimers.clear();
    await _sessionManager.dispose();
  }

  Future<void> _handleStart(Mode mode) async {
    _startTimers.remove(mode.id)?.cancel();
    try {
      await _sessionManager.startSession(
        modeId: mode.id,
        settings: mode.appBlocker,
        strictMode: mode.strictMode,
        modeName: mode.name,
      );
    } catch (error, stackTrace) {
      debugPrint('ModeScheduleCoordinator: failed to start session $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    final stopDuration = mode.duration;
    _stopTimers[mode.id]?.cancel();
    _stopTimers[mode.id] = Timer(stopDuration, () => _handleStop(mode));
  }

  Future<void> _handleStop(Mode mode) async {
    _stopTimers.remove(mode.id)?.cancel();
    try {
      await _sessionManager.stopSession(mode.id);
    } catch (error, stackTrace) {
      debugPrint('ModeScheduleCoordinator: failed to stop session $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    await syncMode(mode);
  }

  DateTime? _nextOccurrence(Mode mode) {
    final schedule = mode.schedule;
    if (!schedule.enabled) {
      return null;
    }

    final now = DateTime.now();
    final hour = schedule.time.hour24;
    final minute = schedule.time.minute;
    final baseDays = schedule.daily || schedule.days.isEmpty
        ? List<int>.generate(7, (index) => index)
        : schedule.days;

    for (var offset = 0; offset < 7; offset++) {
      final candidate = DateTime(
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
