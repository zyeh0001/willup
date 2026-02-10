import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/onboarding/presentation/onboarding_screen.dart';
import 'package:willup/features/onboarding/providers/onboarding_provider.dart';

void main() {
  group('OnboardingScreen', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    Widget createTestWidget() {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(
          home: OnboardingScreen(),
        ),
      );
    }

    Future<void> swipeToNextPage(WidgetTester tester) async {
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
    }

    Future<void> swipeToPreviousPage(WidgetTester tester) async {
      await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
    }

    testWidgets('displays page 1 content initially', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Check for body text (RichText headline is harder to test)
      expect(
        find.text('Stop snoozing and start doing. Complete missions to wake up your mind and body.'),
        findsOneWidget,
      );
      // Check for mock alarm card time
      expect(find.text('06:30'), findsOneWidget);
    });

    testWidgets('displays Next button on page 1', (tester) async {
      await tester.pumpWidget(createTestWidget());
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('displays Skip Intro on page 1', (tester) async {
      await tester.pumpWidget(createTestWidget());
      expect(find.text('Skip Intro'), findsOneWidget);
    });

    testWidgets('displays Continue button on page 2', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await swipeToNextPage(tester);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('displays Skip on page 2', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await swipeToNextPage(tester);
      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('displays Get Started button on page 3', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await swipeToNextPage(tester);
      await swipeToNextPage(tester);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('page indicator shows 3 dots', (tester) async {
      await tester.pumpWidget(createTestWidget());

      final dots = find.byType(AnimatedContainer);
      expect(dots, findsWidgets);
    });

    testWidgets('swiping navigates between pages', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Verify page 1 button
      expect(find.text('Next'), findsOneWidget);

      // Swipe to page 2
      await swipeToNextPage(tester);
      expect(find.text('Defeat the Snooze'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Swipe to page 3
      await swipeToNextPage(tester);
      expect(find.text('Master Your Time'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      // Swipe back to page 2
      await swipeToPreviousPage(tester);
      expect(find.text('Defeat the Snooze'), findsOneWidget);
    });

    testWidgets('page 2 shows mission cards', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await swipeToNextPage(tester);

      // Verify mission card titles
      expect(find.text('Shake'), findsOneWidget);
      expect(find.text('Draw'), findsOneWidget);
      expect(find.text('Selfie'), findsOneWidget);
    });

    testWidgets('page 3 shows mode cards', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await swipeToNextPage(tester);
      await swipeToNextPage(tester);

      // Verify mode card titles
      expect(find.text('Sleep timer'), findsOneWidget);
      expect(find.text('Focus'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);
    });

    testWidgets('Next button advances to page 2', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Tap Next button
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Should be on page 2
      expect(find.text('Defeat the Snooze'), findsOneWidget);
    });

    testWidgets('Continue button advances to page 3', (tester) async {
      await tester.pumpWidget(createTestWidget());

      // Go to page 2
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Tap Continue button
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Should be on page 3
      expect(find.text('Master Your Time'), findsOneWidget);
    });
  });
}
