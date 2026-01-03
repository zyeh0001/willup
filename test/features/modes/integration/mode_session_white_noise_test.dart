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

  @override
  ModeSessionState build() => _initial;

  @override
  Future<void> stop({bool naturalEnd = false}) async {
    stopCalled = true;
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
}
