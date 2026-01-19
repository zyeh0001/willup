import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/active_mode_session.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/features/modes/domain/white_noise_playback_controller.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';

import '../mode_test_fixtures.dart';

class _TestModeSessionController extends ModeSessionController {
  _TestModeSessionController(this._initial);

  final ModeSessionState _initial;
  bool stopCalled = false;
  bool togglePauseCalled = false;
  bool toggleSessionAudioCalled = false;

  @override
  ModeSessionState build() => _initial;

  @override
  Future<void> stop({bool naturalEnd = false}) async {
    stopCalled = true;
  }

  @override
  Future<void> togglePause() async {
    togglePauseCalled = true;
  }

  @override
  Future<void> toggleSessionAudio() async {
    toggleSessionAudioCalled = true;
  }
}

class _FakeWhiteNoisePlaybackController extends WhiteNoisePlaybackController {
  _FakeWhiteNoisePlaybackController(this._initial);

  final WhiteNoisePlaybackState _initial;
  int toggleCalls = 0;
  final List<AppLifecycleState> lifecycleEvents = [];

  @override
  WhiteNoisePlaybackState build() => _initial;

  @override
  Future<void> togglePlayback() async {
    toggleCalls += 1;
    state = state.copyWith(
      status: state.isPlaying
          ? WhiteNoiseStatus.paused
          : WhiteNoiseStatus.playing,
    );
  }

  @override
  void handleLifecycleChange(AppLifecycleState stateChange) {
    lifecycleEvents.add(stateChange);
  }

  @override
  Future<void> stopAndReset() async {
    state = const WhiteNoisePlaybackState();
  }

  @override
  Future<void> prepareFromMode(
    Mode mode, {
    bool startImmediately = true,
  }) async {}

  @override
  Future<void> selectSound(AlarmSound sound, {bool sessionOnly = true}) async {}
}

Mode _mode() => createFocusModeWithWhiteNoise();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ModeSessionScreen wires playback controls and lifecycle', (
    tester,
  ) async {
    final mode = _mode();
    final session = ActiveModeSession(
      modeId: mode.id,
      startedAt: DateTime.now(),
      duration: mode.duration,
      strictMode: false,
    );

    final state = ModeSessionState(
      active: session,
      mode: mode,
      permissionSnapshot: PermissionSnapshot.initial(),
      recentBlocks: const [],
      restoring: false,
    );

    late _TestModeSessionController fakeController;
    late _FakeWhiteNoisePlaybackController fakePlayback;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modeSessionControllerProvider.overrideWith(() {
            fakeController = _TestModeSessionController(state);
            return fakeController;
          }),
          whiteNoisePlaybackControllerProvider.overrideWith(() {
            fakePlayback = _FakeWhiteNoisePlaybackController(
              WhiteNoisePlaybackState(
                modeId: mode.id,
                status: WhiteNoiseStatus.playing,
                sound: mode.whiteNoiseSound,
                available: true,
              ),
            );
            return fakePlayback;
          }),
        ],
        child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
      ),
    );
    // Pump multiple frames to let the widget tree build without waiting for
    // infinite animations (countdown timer, white noise visualization)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Tap the mute button (volume icon) to toggle audio
    // This verifies the button is wired to controller.toggleSessionAudio()
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump();
    expect(fakeController.toggleSessionAudioCalled, isTrue);

    // Verify lifecycle events are forwarded to the playback controller
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(fakePlayback.lifecycleEvents, contains(AppLifecycleState.hidden));

    // Verify stop button is wired to controller.stop()
    // Note: Tap the icon, not the text label, as onPressed is on IconButton
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(fakeController.stopCalled, isTrue);
  });

  testWidgets('ModeSessionScreen shows resume control when session paused', (
    tester,
  ) async {
    final mode = _mode();
    final session = ActiveModeSession(
      modeId: mode.id,
      startedAt: DateTime.now(),
      duration: mode.duration,
      strictMode: false,
    );

    final state = ModeSessionState(
      active: session,
      mode: mode,
      permissionSnapshot: PermissionSnapshot.initial(),
      recentBlocks: const [],
      restoring: false,
      isPaused: true,
    );

    late _TestModeSessionController fakeController;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modeSessionControllerProvider.overrideWith(() {
            fakeController = _TestModeSessionController(state);
            return fakeController;
          }),
          whiteNoisePlaybackControllerProvider.overrideWith(
            () => _FakeWhiteNoisePlaybackController(
              WhiteNoisePlaybackState(
                modeId: mode.id,
                status: WhiteNoiseStatus.paused,
                sound: mode.whiteNoiseSound,
                available: true,
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
      ),
    );
    // Pump multiple frames to let the widget tree build without waiting for
    // infinite animations (countdown timer, white noise visualization)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();

    expect(fakeController.togglePauseCalled, isTrue);
  });

  testWidgets(
    'ModeSessionScreen shows Mute control for external audio',
    (tester) async {
      final externalMode = createTestMode(
        name: 'External Audio',
        type: ModeType.focus,
        duration: const Duration(minutes: 20),
        externalMusicSource: ModeTestSounds.externalMusic,
      );

      final session = ActiveModeSession(
        modeId: externalMode.id,
        startedAt: DateTime.now(),
        duration: externalMode.duration,
        strictMode: false,
      );

      final state = ModeSessionState(
        active: session,
        mode: externalMode,
        permissionSnapshot: PermissionSnapshot.initial(),
        recentBlocks: const [],
        restoring: false,
        externalAudioPaused: false,
      );

      late _TestModeSessionController fakeController;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            modeSessionControllerProvider.overrideWith(() {
              fakeController = _TestModeSessionController(state);
              return fakeController;
            }),
            whiteNoisePlaybackControllerProvider.overrideWith(
              () => _FakeWhiteNoisePlaybackController(
                const WhiteNoisePlaybackState(),
              ),
            ),
          ],
          child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
        ),
      );
      // Pump multiple frames to let the widget tree build without waiting for
      // infinite animations (countdown timer, white noise visualization)
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // External audio shows Mute button (volume_up icon when not muted)
      expect(find.text('Mute'), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await tester.pump();
      expect(fakeController.toggleSessionAudioCalled, isTrue);
    },
  );

  testWidgets(
    'ModeSessionScreen shows Unmute control when external audio is paused',
    (tester) async {
      final externalMode = createTestMode(
        name: 'External Audio',
        type: ModeType.focus,
        duration: const Duration(minutes: 20),
        externalMusicSource: ModeTestSounds.externalMusic,
      );

      final session = ActiveModeSession(
        modeId: externalMode.id,
        startedAt: DateTime.now(),
        duration: externalMode.duration,
        strictMode: false,
      );

      final state = ModeSessionState(
        active: session,
        mode: externalMode,
        permissionSnapshot: PermissionSnapshot.initial(),
        recentBlocks: const [],
        restoring: false,
        externalAudioPaused: true, // Audio is paused
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            modeSessionControllerProvider.overrideWith(
              () => _TestModeSessionController(state),
            ),
            whiteNoisePlaybackControllerProvider.overrideWith(
              () => _FakeWhiteNoisePlaybackController(
                const WhiteNoisePlaybackState(),
              ),
            ),
          ],
          child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
        ),
      );
      // Pump multiple frames to let the widget tree build without waiting for
      // infinite animations (countdown timer, white noise visualization)
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // External audio paused shows Unmute button (volume_off icon when muted)
      expect(find.text('Unmute'), findsOneWidget);
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    },
  );

  testWidgets('ModeSessionScreen hides pause/stop in strict mode', (tester) async {
    final mode = createTestMode(
      name: 'Strict Mode',
      type: ModeType.focus,
      duration: const Duration(minutes: 20),
      whiteNoise: true,
      whiteNoiseSound: ModeTestSounds.campfire,
      strictMode: true,
    );
    final session = ActiveModeSession(
      modeId: mode.id,
      startedAt: DateTime.now(),
      duration: mode.duration,
      strictMode: true,
    );

    final state = ModeSessionState(
      active: session,
      mode: mode,
      permissionSnapshot: PermissionSnapshot.initial(),
      recentBlocks: const [],
      restoring: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modeSessionControllerProvider.overrideWith(
            () => _TestModeSessionController(state),
          ),
          whiteNoisePlaybackControllerProvider.overrideWith(
            () => _FakeWhiteNoisePlaybackController(
              WhiteNoisePlaybackState(
                modeId: mode.id,
                status: WhiteNoiseStatus.playing,
                sound: mode.whiteNoiseSound,
                available: true,
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.pause_rounded), findsNothing);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
  });

  testWidgets('ModeSessionScreen allows stop when strict mode expires', (
    tester,
  ) async {
    final mode = createTestMode(
      name: 'Strict Mode',
      type: ModeType.focus,
      duration: const Duration(minutes: 1),
      whiteNoise: true,
      whiteNoiseSound: ModeTestSounds.campfire,
      strictMode: true,
    );
    final session = ActiveModeSession(
      modeId: mode.id,
      startedAt: DateTime.now().subtract(const Duration(minutes: 2)),
      duration: mode.duration,
      strictMode: true,
    );

    final state = ModeSessionState(
      active: session,
      mode: mode,
      permissionSnapshot: PermissionSnapshot.initial(),
      recentBlocks: const [],
      restoring: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modeSessionControllerProvider.overrideWith(
            () => _TestModeSessionController(state),
          ),
          whiteNoisePlaybackControllerProvider.overrideWith(
            () => _FakeWhiteNoisePlaybackController(
              WhiteNoisePlaybackState(
                modeId: mode.id,
                status: WhiteNoiseStatus.playing,
                sound: mode.whiteNoiseSound,
                available: true,
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
  });
}
