import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';

import '../mode_test_fixtures.dart';

void main() {
  group('Mode Settings Audio UI', () {
    Widget buildTestWidget(Mode mode) {
      return ProviderScope(
        child: MaterialApp(
          home: ModeSettingScreen(args: ModeSettingScreenArgs(mode: mode)),
        ),
      );
    }

    testWidgets('Audio section shows OptionCard with Switch', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(type: ModeType.custom);

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Audio'), findsOneWidget);
      expect(find.byType(Switch), findsWidgets);
    });

    testWidgets('Sleep mode shows explanatory note when audio is enabled', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(
        type: ModeType.preSleep,
        whiteNoise: true,
        whiteNoiseSound: ModeTestSounds.rain,
      );

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'Sleep mode behavior: Audio will automatically stop when the session ends.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Sleep mode does NOT show note when audio is disabled', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(type: ModeType.preSleep);

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'Sleep mode behavior: Audio will automatically stop when the session ends.',
        ),
        findsNothing,
      );
    });

    testWidgets('Focus mode does NOT show explanatory note', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(
        type: ModeType.focus,
        whiteNoise: true,
        whiteNoiseSound: ModeTestSounds.rain,
      );

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'Sleep mode behavior: Audio will automatically stop when the session ends.',
        ),
        findsNothing,
      );
    });

    testWidgets('Custom mode does NOT show explanatory note', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(type: ModeType.custom, whiteNoise: true);

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'Sleep mode behavior: Audio will automatically stop when the session ends.',
        ),
        findsNothing,
      );
    });

    testWidgets('Audio subtitle shows descriptive text when disabled', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(type: ModeType.custom, whiteNoise: false);

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Play white noise or external music'), findsOneWidget);
    });

    testWidgets('Audio subtitle shows "Use external music" when selected', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(
        type: ModeType.custom,
        externalMusicSource: ModeTestSounds.externalMusic,
      );

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Use external music'), findsOneWidget);
    });

    testWidgets('Audio OptionCard exists and has switch', (
      WidgetTester tester,
    ) async {
      // Arrange
      final mode = createTestMode(
        type: ModeType.custom,
        whiteNoise: true,
        whiteNoiseSound: ModeTestSounds.rain,
      );

      // Act
      await tester.pumpWidget(buildTestWidget(mode));
      await tester.pumpAndSettle();

      // Assert - Audio OptionCard should exist
      expect(find.text('Audio'), findsOneWidget);
      // Should have at least one Switch widget
      expect(find.byType(Switch), findsWidgets);
    });
  });
}
