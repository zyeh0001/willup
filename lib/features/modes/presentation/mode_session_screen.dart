import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';
import 'package:willup/features/modes/presentation/widgets/animated_timer_display.dart';
import 'package:willup/features/modes/presentation/widgets/session_control_bar.dart';
import 'package:willup/features/modes/presentation/widgets/session_settings_overlay.dart';

enum ModeSessionEntry { quickStart, intercept, resume }

class ModeSessionRouteArgs {
  const ModeSessionRouteArgs({
    this.mode,
    this.modeId,
    this.entry = ModeSessionEntry.quickStart,
  });

  final Mode? mode;
  final String? modeId;
  final ModeSessionEntry entry;
}

class ModeSessionScreen extends ConsumerStatefulWidget {
  const ModeSessionScreen({
    super.key,
    this.mode,
    this.popOnStop = true,
    this.entry = ModeSessionEntry.quickStart,
  });

  final Mode? mode;
  final bool popOnStop;
  final ModeSessionEntry entry;

  @override
  ConsumerState<ModeSessionScreen> createState() => _ModeSessionScreenState();
}

class _ModeSessionScreenState extends ConsumerState<ModeSessionScreen> {
  Timer? _ticker;
  AppLifecycleListener? _lifecycleListener;
  bool? _previouslyActive;

  @override
  void initState() {
    super.initState();

    // Keep screen awake during mode session
    WakelockPlus.enable();

    // Allow rotation on this screen only
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Enable full-screen immersive mode (hide status bar and navigation bar)
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
      overlays: [],
    );

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
    _lifecycleListener = AppLifecycleListener(
      onStateChange: _handleLifecycleChange,
    );
  }

  @override
  void dispose() {
    // Allow screen to sleep again
    WakelockPlus.disable();

    // Restore portrait-only orientation when leaving this screen
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Restore system UI when leaving this screen
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );

    _ticker?.cancel();
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(modeSessionControllerProvider);
    final controller = ref.read(modeSessionControllerProvider.notifier);
    final Mode? mode = state.mode ?? widget.mode;
    final bool hasActiveSession = state.isActive && mode != null;
    final Duration remaining = state.remaining;

    // Detect when session ends naturally (was active, now inactive)
    if (_previouslyActive == true && !hasActiveSession) {
      // Session just ended - navigate back to modes
      // (notification is sent by ModeSessionController)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go('/modes');
      });
    }
    _previouslyActive = hasActiveSession;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        await _attemptPopOrRedirect();
      },
      child: Scaffold(
        backgroundColor: AppColorsNew.bg, // Dark background
        body: !hasActiveSession
            ? const SizedBox.shrink() // Will auto-navigate away, so just show nothing
            : _ActiveSessionView(
                mode: mode,
                state: state,
                remaining: remaining,
                onBack: _popOrGoHome,
                onStop: () async {
                  await controller.stop();
                  if (!mounted || !widget.popOnStop) {
                    return;
                  }
                  _popOrGoHome();
                },
              ),
      ),
    );
  }

  Future<void> _attemptPopOrRedirect() async {
    final bool shouldPop = await _handleBackNavigation(context);
    if (!mounted || !shouldPop) {
      return;
    }
    _popOrGoHome();
  }

  void _popOrGoHome() {
    if (!mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go('/alarms');
    }
  }

  Future<bool> _handleBackNavigation(BuildContext context) async {
    switch (widget.entry) {
      case ModeSessionEntry.intercept:
      case ModeSessionEntry.resume:
      case ModeSessionEntry.quickStart:
        return true;
    }
  }

  void _handleLifecycleChange(AppLifecycleState state) {
    ref
        .read(whiteNoisePlaybackControllerProvider.notifier)
        .handleLifecycleChange(state);

    // Pause/resume timer based on lifecycle to save battery
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _ticker?.cancel();
      _ticker = null;
    } else if (state == AppLifecycleState.resumed && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }
}

class _ActiveSessionView extends ConsumerWidget {
  const _ActiveSessionView({
    required this.mode,
    required this.state,
    required this.remaining,
    required this.onBack,
    required this.onStop,
  });

  final Mode mode;
  final ModeSessionState state;
  final Duration remaining;
  final VoidCallback onBack;
  final Future<void> Function() onStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool strictModeEnabled = state.active?.strictMode ?? mode.strictMode;
    final bool canStopSessionEarly =
        !strictModeEnabled || remaining <= Duration.zero;

    final playbackState = ref.watch(whiteNoisePlaybackControllerProvider);
    final controller = ref.read(modeSessionControllerProvider.notifier);

    final bool usesExternalAudio =
        !mode.whiteNoise && mode.externalMusicSource != null;
    final bool showAudioControl = mode.whiteNoise || usesExternalAudio;
    final bool isAudioMuted = mode.whiteNoise
        ? !playbackState.isPlaying
        : state.externalAudioPaused;
    const String muteLabel = 'Mute';
    const String unmuteLabel = 'Unmute';

    return Stack(
      children: [
        // Base layer: Timer + Control Bar
        SafeArea(
          child: OrientationBuilder(
            builder: (context, orientation) {
              return orientation == Orientation.portrait
                  ? _PortraitLayout(
                      remaining: remaining,
                      isPaused: state.isPaused,
                      strictMode: strictModeEnabled,
                      canStopSessionEarly: canStopSessionEarly,
                      showMute: showAudioControl,
                      isMuted: isAudioMuted,
                      onPause: () => controller.togglePause(),
                      onStop: onStop,
                      onMute: () => controller.toggleSessionAudio(),
                      muteLabel: muteLabel,
                      unmuteLabel: unmuteLabel,
                    )
                  : _LandscapeLayout(
                      remaining: remaining,
                      isPaused: state.isPaused,
                      strictMode: strictModeEnabled,
                      canStopSessionEarly: canStopSessionEarly,
                      showMute: showAudioControl,
                      isMuted: isAudioMuted,
                      onPause: () => controller.togglePause(),
                      onStop: onStop,
                      onMute: () => controller.toggleSessionAudio(),
                      muteLabel: muteLabel,
                      unmuteLabel: unmuteLabel,
                    );
            },
          ),
        ),
        // Overlay layer: Back button (top-left)
        Positioned(
          top: MediaQuery.of(context).padding.top + AppTokens.s4,
          left: AppTokens.s4,
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            iconSize: AppTokens.iconLg,
            style: IconButton.styleFrom(
              backgroundColor: AppColorsNew.surface100,
              foregroundColor: AppColorsNew.foreground,
            ),
            onPressed: onBack,
          ),
        ),
        // Overlay layer: Settings icon (top-right)
        SessionSettingsOverlay(),
      ],
    );
  }
}

/// Portrait layout: Timer centered vertically, controls at bottom
class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({
    required this.remaining,
    required this.isPaused,
    required this.strictMode,
    required this.canStopSessionEarly,
    required this.showMute,
    required this.isMuted,
    required this.onPause,
    required this.onStop,
    required this.onMute,
    required this.muteLabel,
    required this.unmuteLabel,
  });

  final Duration remaining;
  final bool isPaused;
  final bool strictMode;
  final bool canStopSessionEarly;
  final bool showMute;
  final bool isMuted;
  final VoidCallback onPause;
  final Future<void> Function() onStop;
  final VoidCallback onMute;
  final String muteLabel;
  final String unmuteLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: AnimatedTimerDisplay(
            remaining: remaining,
            isPaused: isPaused,
            strictMode: strictMode,
          ),
        ),
        SessionControlBar(
          canPause: canStopSessionEarly,
          canStop: canStopSessionEarly,
          isPaused: isPaused,
          showMute: showMute,
          isMuted: isMuted,
          onPause: onPause,
          onStop: () => unawaited(onStop()),
          onMute: onMute,
          muteLabel: muteLabel,
          unmuteLabel: unmuteLabel,
        ),
      ],
    );
  }
}

/// Landscape layout: Timer centered, controls below (same as portrait but more compact)
class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({
    required this.remaining,
    required this.isPaused,
    required this.strictMode,
    required this.canStopSessionEarly,
    required this.showMute,
    required this.isMuted,
    required this.onPause,
    required this.onStop,
    required this.onMute,
    required this.muteLabel,
    required this.unmuteLabel,
  });

  final Duration remaining;
  final bool isPaused;
  final bool strictMode;
  final bool canStopSessionEarly;
  final bool showMute;
  final bool isMuted;
  final VoidCallback onPause;
  final Future<void> Function() onStop;
  final VoidCallback onMute;
  final String muteLabel;
  final String unmuteLabel;

  @override
  Widget build(BuildContext context) {
    // Use same vertical layout as portrait, but with tighter spacing for landscape
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AnimatedTimerDisplay(
              remaining: remaining,
              isPaused: isPaused,
              strictMode: strictMode,
            ),
          ),
        ),
        // More compact control bar for landscape
        SessionControlBar(
          canPause: canStopSessionEarly,
          canStop: canStopSessionEarly,
          isPaused: isPaused,
          showMute: showMute,
          isMuted: isMuted,
          onPause: onPause,
          onStop: () => unawaited(onStop()),
          onMute: onMute,
          isCompact: true, // Use compact mode for landscape
          muteLabel: muteLabel,
          unmuteLabel: unmuteLabel,
        ),
      ],
    );
  }
}
