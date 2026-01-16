import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:willup/features/modes/domain/white_noise_playback_controller.dart';
import 'package:willup/features/modes/presentation/widgets/white_noise_control_card.dart';

import '../mode_test_fixtures.dart';

void main() {
  WhiteNoisePlaybackState buildState(WhiteNoiseStatus status) {
    return WhiteNoisePlaybackState(
      status: status,
      modeId: 'mode-123',
      sound: ModeTestSounds.campfire,
      available: true,
    );
  }

  testWidgets('shows pause button when playing and triggers callback', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WhiteNoiseControlCard(
            state: buildState(WhiteNoiseStatus.playing),
            onPlayPause: () => tapped = true,
            onOpenPicker: () {},
          ),
        ),
      ),
    );

    final pauseFinder = find.byIcon(Icons.pause_rounded);
    expect(pauseFinder, findsOneWidget);

    await tester.tap(pauseFinder);
    await tester.pump();

    expect(tapped, isTrue);
  });

  testWidgets('tapping card body opens picker callback', (tester) async {
    var pickerTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WhiteNoiseControlCard(
            state: buildState(WhiteNoiseStatus.paused),
            onPlayPause: () {},
            onOpenPicker: () => pickerTapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('White noise'));
    await tester.pump();

    expect(pickerTapped, isTrue);
  });
}
