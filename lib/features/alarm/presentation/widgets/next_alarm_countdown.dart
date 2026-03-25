import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/alarm/services/next_trigger_calculator.dart';

/// Displays "Next alarm rings in..." with real-time countdown
class NextAlarmCountdown extends ConsumerStatefulWidget {
  const NextAlarmCountdown({super.key});

  @override
  ConsumerState<NextAlarmCountdown> createState() => _NextAlarmCountdownState();
}

class _NextAlarmCountdownState extends ConsumerState<NextAlarmCountdown> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    // Update every second for more accurate countdown
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final alarmsAsync = ref.watch(alarmsProvider);

    return alarmsAsync.when(
      data: (alarms) {
        final nextAlarm = _findNextAlarm(alarms);
        if (nextAlarm == null) {
          return const SizedBox.shrink();
        }

        final timeText = _formatCountdown(nextAlarm);
        if (timeText == null) {
          return const SizedBox.shrink();
        }

        final baseStyle = Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold);
        final primaryColor = Theme.of(context).colorScheme.primary;

        return Padding(
          padding: EdgeInsets.only(bottom: AppTokens.s4),
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Next alarm rings in '),
                TextSpan(
                  text: timeText,
                  style: TextStyle(color: primaryColor),
                ),
              ],
            ),
            style: baseStyle,
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }

  /// Find the next alarm that will ring
  DateTime? _findNextAlarm(List<Alarm> alarms) {
    DateTime? nextTrigger;

    for (final alarm in alarms) {
      final trigger = NextTriggerCalculator.calculateNext(alarm);
      if (trigger != null) {
        if (nextTrigger == null || trigger.isBefore(nextTrigger)) {
          nextTrigger = trigger;
        }
      }
    }

    return nextTrigger;
  }

  /// Format the countdown time (returns just the time portion)
  String? _formatCountdown(DateTime nextAlarmTime) {
    final difference = nextAlarmTime.difference(_now);

    // If alarm time has passed, don't show anything
    if (difference.isNegative) {
      return null;
    }

    final totalMinutes = difference.inMinutes;

    if (totalMinutes < 1) {
      return 'less than a minute';
    }

    if (difference.inHours >= 24) {
      // Show days for alarms more than 24 hours away
      final days = difference.inDays;
      if (days == 1) {
        return '1 day';
      }
      return '$days days';
    }

    // Format as "X hr Y min"
    return _formatTimeUntilShort(difference);
  }

  /// Format duration as "2 hr 30 min" or "30 min"
  String _formatTimeUntilShort(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0 && minutes > 0) {
      return '$hours hr $minutes min';
    } else if (hours > 0) {
      return '$hours hr';
    }
    return '$minutes min';
  }
}
