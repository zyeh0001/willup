import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/active_mode_session.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/features/modes/domain/white_noise_playback_controller.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';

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

Mode _mode() {
  return Mode.create(
    name: 'Focus',
    type: ModeType.focus,
    duration: const Duration(minutes: 25),
    whiteNoise: true,
    whiteNoiseSound: const AlarmSound.appAsset(
      assetPath: 'assets/audio/white_noise/campfire.mp3',
    ),
    appBlocker: AppBlockerSettings.disabled(),
    doNotDisturb: true,
    strictMode: false,
    schedule: ModeSchedule.disabled(),
  );
}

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
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(fakePlayback.toggleCalls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(fakePlayback.lifecycleEvents, contains(AppLifecycleState.hidden));

    await tester.tap(find.text('Stop Session'));
    await tester.pump();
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
    late _FakeWhiteNoisePlaybackController fakePlayback;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modeSessionControllerProvider.overrideWith(() {
            fakeController = _TestModeSessionController(state);
            return fakeController;
          }),
          whiteNoisePlaybackControllerProvider.overrideWith(() {
            return _FakeWhiteNoisePlaybackController(
              WhiteNoisePlaybackState(
                modeId: mode.id,
                status: WhiteNoiseStatus.paused,
                sound: mode.whiteNoiseSound,
                available: true,
              ),
            );
          }),
        ],
        child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();

    expect(fakeController.togglePauseCalled, isTrue);
  });

  testWidgets(
    'ModeSessionScreen surfaces external audio pause/resume controls',
    (tester) async {
      final externalMode = Mode.create(
        name: 'External Audio',
        type: ModeType.focus,
        duration: const Duration(minutes: 20),
        whiteNoise: false,
        externalMusicSource: const AlarmSound.appAsset(
          assetPath: 'assets/audio/external.mp3',
          loop: true,
        ),
        appBlocker: AppBlockerSettings.disabled(),
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      final session = ActiveModeSession(
        modeId: externalMode.id,
        startedAt: DateTime.now(),
        duration: externalMode.duration,
        strictMode: false,
      );

      ModeSessionState buildState({required bool pausedAudio}) {
        return ModeSessionState(
          active: session,
          mode: externalMode,
          permissionSnapshot: PermissionSnapshot.initial(),
          recentBlocks: const [],
          restoring: false,
          externalAudioPaused: pausedAudio,
        );
      }

      late _TestModeSessionController fakeController;

      Future<void> pumpWithState(ModeSessionState state) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              modeSessionControllerProvider.overrideWith(() {
                fakeController = _TestModeSessionController(state);
                return fakeController;
              }),
              whiteNoisePlaybackControllerProvider.overrideWith(() {
                return _FakeWhiteNoisePlaybackController(
                  const WhiteNoisePlaybackState(),
                );
              }),
            ],
            child: const MaterialApp(home: ModeSessionScreen(popOnStop: false)),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Initially audio is playing, so Pause Music button should show
      await pumpWithState(buildState(pausedAudio: false));
      expect(find.text('Pause Music'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await tester.pump();
      expect(fakeController.toggleSessionAudioCalled, isTrue);

      // When audio is flagged as paused, Resume Music label should appear
      await pumpWithState(buildState(pausedAudio: true));
      expect(find.text('Resume Music'), findsOneWidget);
    },
  );
}
