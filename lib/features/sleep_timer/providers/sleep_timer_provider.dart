import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer_controller.dart';

/// Provider for the sleep timer controller and state
///
/// This provider manages the entire sleep timer lifecycle:
/// - Configuration (duration, white noise settings)
/// - Execution (start, stop, countdown)
/// - Completion (notification, media control)
///
/// Usage:
/// ```dart
/// // Access state
/// final timer = ref.watch(sleepTimerProvider);
///
/// // Access controller methods
/// ref.read(sleepTimerProvider.notifier).startTimer();
/// ref.read(sleepTimerProvider.notifier).stopTimer();
/// ref.read(sleepTimerProvider.notifier).setDuration(Duration(minutes: 45));
/// ```
final sleepTimerProvider =
    NotifierProvider<SleepTimerController, SleepTimer>(
  SleepTimerController.new,
);
