import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/sleep_timer/services/sleep_timer_background_service.dart';

void main() {
  group('SleepTimerBackgroundService', () {
    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await SleepTimerBackgroundService.initialize();
    });

    group('scheduleCompletion', () {
      test('schedules completion at specified time', () async {
        final endTime = DateTime.now().add(const Duration(hours: 1));

        // Should not throw
        await expectLater(
          SleepTimerBackgroundService.scheduleCompletion(endTime),
          completes,
        );

        // Verify it was scheduled
        final isScheduled = await SleepTimerBackgroundService.isScheduled();
        expect(isScheduled, true);
      });

      test('cancels previous completion when scheduling new one', () async {
        final firstEndTime = DateTime.now().add(const Duration(hours: 1));
        final secondEndTime = DateTime.now().add(const Duration(hours: 2));

        await SleepTimerBackgroundService.scheduleCompletion(firstEndTime);
        expect(await SleepTimerBackgroundService.isScheduled(), true);

        await SleepTimerBackgroundService.scheduleCompletion(secondEndTime);
        expect(await SleepTimerBackgroundService.isScheduled(), true);
      });
    });

    group('cancel', () {
      test('cancels scheduled completion', () async {
        final endTime = DateTime.now().add(const Duration(hours: 1));

        await SleepTimerBackgroundService.scheduleCompletion(endTime);
        expect(await SleepTimerBackgroundService.isScheduled(), true);

        await SleepTimerBackgroundService.cancel();
        expect(await SleepTimerBackgroundService.isScheduled(), false);
      });

      test('succeeds when no completion is scheduled', () async {
        // Should not throw
        await expectLater(
          SleepTimerBackgroundService.cancel(),
          completes,
        );
      });
    });

    group('isScheduled', () {
      test('returns false when no completion is scheduled', () async {
        await SleepTimerBackgroundService.cancel();
        final isScheduled = await SleepTimerBackgroundService.isScheduled();
        expect(isScheduled, false);
      });

      test('returns true when completion is scheduled', () async {
        final endTime = DateTime.now().add(const Duration(hours: 1));
        await SleepTimerBackgroundService.scheduleCompletion(endTime);

        final isScheduled = await SleepTimerBackgroundService.isScheduled();
        expect(isScheduled, true);
      });
    });
  });
}
