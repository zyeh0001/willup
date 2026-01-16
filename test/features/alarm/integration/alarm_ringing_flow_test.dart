import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/presentation/alarm_ringing_screen.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';

/// Test notifier that provides mock alarm data
class _MockAlarmsNotifier extends AlarmsNotifier {
  _MockAlarmsNotifier(this.mockAlarms);

  final List<Alarm> mockAlarms;

  @override
  AsyncValue<List<Alarm>> build() {
    // Return mock data immediately
    return AsyncValue.data(mockAlarms);
  }
}

/// Integration tests for alarm ringing and mission flow
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Alarm Ringing Screen Integration Tests', () {
    Alarm createTestAlarm({
      required String id,
      required String label,
      bool hasMissions = false,
      bool snoozeEnabled = true,
    }) {
      // Set nextTriggerAtLocal to 1 minute ago so the alarm appears as "overdue"
      // This allows ActiveAlarmResolver to identify it as the currently ringing alarm
      final overdueTime = DateTime.now().subtract(const Duration(minutes: 1));

      return Alarm(
        id: id,
        timeLocal: const TimeLocal(hour: 7, minute: 0),
        timezone: 'America/New_York',
        label: label,
        recurrence: const RecurrenceRule.weekly(days: {1, 2, 3, 4, 5}),
        enabled: true,
        missions: hasMissions
            ? const [
                MissionRequirement.selfie(),
                MissionRequirement.shake(targetCount: 50),
              ]
            : const [],
        sound: const AlarmSound.systemRingtone(ringtoneId: 'default'),
        vibration: const VibrationConfig(enabled: true),
        snooze: SnoozeConfig(
          enabled: snoozeEnabled,
          intervalMinutes: 5,
          maxCount: 3,
        ),
        volumeRamp: const VolumeRamp(enabled: false),
        currentSnoozeCount: 0,
        nextTriggerAtLocal: overdueTime,
        updatedAt: DateTime.now(),
      );
    }

    testWidgets('displays alarm ringing screen with correct time and quote',
        (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-1',
        label: 'Morning Alarm',
        hasMissions: false,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Check that basic elements are displayed
      expect(find.byType(AlarmRingingScreen), findsOneWidget);
      expect(find.byIcon(Icons.alarm), findsOneWidget);

      // Verify time display exists (format: HH:MM)
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data != null &&
              RegExp(r'\d{2}:\d{2}').hasMatch(widget.data!),
        ),
        findsAtLeastNWidgets(1),
      );

      // Verify a motivational quote is displayed
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data != null &&
              widget.data!.length > 20, // Quotes are longer than 20 chars
        ),
        findsAtLeastNWidgets(1),
      );
    });

    testWidgets('displays start mission button when alarm has missions',
        (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-2',
        label: 'Mission Alarm',
        hasMissions: true,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Verify "Start Mission" button is displayed
      expect(find.text('Start Mission'), findsOneWidget);
    });

    testWidgets('displays dismiss alarm button when alarm has no missions',
        (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-3',
        label: 'Simple Alarm',
        hasMissions: false,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Verify "Dismiss Alarm" button is displayed
      expect(find.text('Dismiss Alarm'), findsOneWidget);
    });

    testWidgets('displays snooze button when snooze is enabled',
        (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-4',
        label: 'Snooze Alarm',
        hasMissions: false,
        snoozeEnabled: true,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Verify snooze button is displayed
      expect(find.text('Snooze'), findsOneWidget);
    });

    testWidgets('does not display snooze button when snooze is disabled',
        (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-5',
        label: 'No Snooze Alarm',
        hasMissions: false,
        snoozeEnabled: false,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Verify snooze button is NOT displayed
      expect(find.text('Snooze'), findsNothing);
    });

    testWidgets('prevents back navigation', (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-6',
        label: 'Non-Dismissable Alarm',
        hasMissions: false,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Verify PopScope with canPop = false
      final popScope = find.byType(PopScope);
      expect(popScope, findsOneWidget);
      expect(
        tester.widget<PopScope>(popScope).canPop,
        isFalse,
        reason: 'Back button should be disabled on alarm ringing screen',
      );
    });

    testWidgets('displays weather information', (tester) async {
      // Arrange
      final alarm = createTestAlarm(
        id: 'test-alarm-7',
        label: 'Weather Alarm',
        hasMissions: false,
      );

      final container = ProviderContainer(
        overrides: [
          alarmsProvider.overrideWith(() => _MockAlarmsNotifier([alarm])),
        ],
      );
      addTearDown(container.dispose);

      // Act
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: AlarmRingingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Verify weather display (temperature)
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data != null &&
              widget.data!.contains('°C'),
        ),
        findsOneWidget,
      );
    });
  });
}
