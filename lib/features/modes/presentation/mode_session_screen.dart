import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/features/modes/providers/white_noise_playback_provider.dart';
import 'package:willup/features/modes/presentation/widgets/white_noise_control_card.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/sound_picker_modal.dart';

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
  String? _lastModeName;

  @override
  void initState() {
    super.initState();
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

    // Track mode name when active
    if (mode != null) {
      _lastModeName = mode.name;
    }

    // Detect when session ends naturally (was active, now inactive)
    if (_previouslyActive == true && !hasActiveSession) {
      // Session just ended - navigate back to modes and show notification
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final modeName = _lastModeName ?? 'Mode';
        context.go('/modes');
        await _showModeFinishedNotification(modeName);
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
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(mode?.name ?? 'Active Session'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _attemptPopOrRedirect,
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: hasActiveSession
                ? _ActiveSessionView(
                    mode: mode,
                    state: state,
                    remaining: remaining,
                    onStop: () async {
                      await controller.stop();
                      if (!mounted || !widget.popOnStop) {
                        return;
                      }
                      _popOrGoHome();
                    },
                  )
                : const SizedBox.shrink(), // Will auto-navigate away, so just show nothing
          ),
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
  }

  Future<void> _showModeFinishedNotification(String modeName) async {
    final notifications = FlutterLocalNotificationsPlugin();

    const androidDetails = AndroidNotificationDetails(
      'mode_completion',
      'Mode Completion',
      channelDescription: 'Notifications for mode completion',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await notifications.show(
      modeName.hashCode, // unique notification id based on mode name
      'Mode finished',
      '$modeName finished',
      notificationDetails,
    );
  }
}

class _ActiveSessionView extends ConsumerWidget {
  const _ActiveSessionView({
    required this.mode,
    required this.state,
    required this.remaining,
    required this.onStop,
  });

  final Mode mode;
  final ModeSessionState state;
  final Duration remaining;
  final Future<void> Function() onStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appBlockerSettings = mode.appBlocker;
    final bool doNotDisturbEnabled =
        state.doNotDisturbActive ?? mode.doNotDisturb;
    final bool? doNotDisturbAccessGranted = state.doNotDisturbAccessGranted;
    final bool doNotDisturbPermissionRequired =
        doNotDisturbAccessGranted == false;
    final bool strictModeEnabled = state.active?.strictMode ?? mode.strictMode;
    final int appCount = appBlockerSettings.blockedTargets
        .where((BlockedTarget target) => target.type == BlockedTargetType.app)
        .length;
    final int websiteCount = appBlockerSettings.blockedTargets
        .where(
          (BlockedTarget target) => target.type == BlockedTargetType.website,
        )
        .length;
    final String subtitle = <String>[
      if (appCount > 0) '$appCount app${appCount == 1 ? '' : 's'}',
      if (websiteCount > 0)
        '$websiteCount website${websiteCount == 1 ? '' : 's'}',
    ].join(', ');

    final Color enabledColor = theme.colorScheme.primary;
    final Color disabledColor = theme.disabledColor;

    final bool canStopSessionEarly =
        !strictModeEnabled || remaining <= Duration.zero;
    final playbackState = ref.watch(whiteNoisePlaybackControllerProvider);
    final playbackController = ref.read(
      whiteNoisePlaybackControllerProvider.notifier,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    Text(
                      remaining == Duration.zero
                          ? 'Session Complete'
                          : 'Session Active',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _formatDuration(remaining),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.shield_moon_outlined),
                  title: const Text('App Blocker'),
                  subtitle: Text(
                    appBlockerSettings.enabled
                        ? (subtitle.isEmpty ? 'Enabled' : 'Enabled · $subtitle')
                        : 'Disabled',
                  ),
                  trailing: Icon(
                    appBlockerSettings.enabled
                        ? Icons.check_circle
                        : Icons.cancel,
                    color: appBlockerSettings.enabled
                        ? Colors.green
                        : Colors.grey,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              WhiteNoiseControlCard(
                state: playbackState,
                onPlayPause: () async {
                  if (!playbackState.canControl) {
                    return;
                  }
                  await playbackController.togglePlayback();
                },
                onOpenPicker: () => _openWhiteNoisePicker(
                  context: context,
                  mode: mode,
                  playbackState: playbackState,
                  controller: playbackController,
                ),
              ),
              const SizedBox(height: 12),
              OptionCard(
                icon: Icons.notifications_off,
                title: 'Do Not Disturb',
                subtitle: doNotDisturbPermissionRequired
                    ? 'Permission required'
                    : (doNotDisturbEnabled ? 'Enabled' : 'Disabled'),
                trailing: Icon(
                  doNotDisturbEnabled ? Icons.check_circle : Icons.cancel,
                  color: doNotDisturbPermissionRequired
                      ? theme.colorScheme.error
                      : (doNotDisturbEnabled ? enabledColor : disabledColor),
                ),
                onTap: () async {
                  final notifier = ref.read(
                    modeSessionControllerProvider.notifier,
                  );
                  final result = await notifier.toggleDoNotDisturb();
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  if (result == null) {
                    showReplacingSnackBar(
                      context,
                      const SnackBar(
                        content: Text(
                          'Do Not Disturb not supported on this device.',
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    return;
                  }
                  if (!result.accessGranted) {
                    showReplacingSnackBar(
                      context,
                      SnackBar(
                        content: const Text(
                          'Grant Do Not Disturb access to manage this mode.',
                        ),
                        action: SnackBarAction(
                          label: 'Settings',
                          onPressed: () => notifier.openDoNotDisturbSettings(),
                        ),
                      ),
                    );
                    return;
                  }
                  showReplacingSnackBar(
                    context,
                    SnackBar(
                      content: Text(
                        result.enabled
                            ? 'Do Not Disturb enabled'
                            : 'Do Not Disturb disabled',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              OptionCard(
                icon: Icons.lock,
                title: 'Strict mode',
                subtitle: strictModeEnabled
                    ? 'Stopping early is restricted'
                    : 'You can stop anytime',
                trailing: Icon(
                  strictModeEnabled ? Icons.check_circle : Icons.cancel,
                  color: strictModeEnabled ? enabledColor : disabledColor,
                ),
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    state.errorMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _RecentBlocksList(logs: state.recentBlocks),
              const SizedBox(height: 24),
            ],
          ),
        ),
        if (canStopSessionEarly)
          FilledButton.icon(
            onPressed: () => onStop(),
            icon: const Icon(Icons.stop_circle),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            label: const Text('Stop Session'),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            child: Text(
              'Strict mode is active. The session will unlock once the timer completes.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.disabledColor,
              ),
            ),
          ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final Duration target = duration.isNegative ? Duration.zero : duration;
    final int hours = target.inHours;
    final int minutes = target.inMinutes.remainder(60);
    final int seconds = target.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _openWhiteNoisePicker({
    required BuildContext context,
    required Mode mode,
    required WhiteNoisePlaybackState playbackState,
    required WhiteNoisePlaybackController controller,
  }) async {
    if (!playbackState.canControl) {
      return;
    }
    final AlarmSound? initialSound =
        playbackState.sound ??
        mode.whiteNoiseSound ??
        _defaultWhiteNoiseSound();
    if (initialSound == null) {
      return;
    }
    final result = await SoundPickerModal.show(
      context,
      initialSound: initialSound,
      initialVolume: mode.whiteNoiseVolume,
      type: SoundPickerType.whiteNoise,
    );
    if (result != null) {
      await controller.selectSound(result.sound, sessionOnly: true);
    }
  }

  AlarmSound? _defaultWhiteNoiseSound() {
    final sounds = AppAssetSoundService.getWhiteNoiseSounds();
    if (sounds.isEmpty) {
      return null;
    }
    return AlarmSound.appAsset(assetPath: sounds.first.assetPath);
  }
}

class _RecentBlocksList extends StatelessWidget {
  const _RecentBlocksList({required this.logs});

  final List<BlockAttemptLog> logs;

  String _surfaceLabel(BlockSurface surface) {
    switch (surface) {
      case BlockSurface.fullScreen:
        return 'Full screen';
      case BlockSurface.splitScreen:
        return 'Split screen';
      case BlockSurface.popUp:
        return 'Pop-up';
      case BlockSurface.webView:
        return 'Web view';
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Card(
      child: ExpansionTile(
        initiallyExpanded: logs.isNotEmpty,
        leading: const Icon(Icons.shield),
        title: Text('Recent blocks', style: textTheme.titleMedium),
        subtitle: Text(
          logs.isEmpty
              ? 'No block attempts yet'
              : '${logs.length} attempt${logs.length == 1 ? '' : 's'}',
        ),
        childrenPadding: const EdgeInsets.only(bottom: 12),
        children: logs.isEmpty
            ? <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'We will show new block attempts here once they occur.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ]
            : <Widget>[
                const Divider(height: 1),
                ...List.generate(logs.length, (int index) {
                  final BlockAttemptLog log = logs[index];
                  final String timeLabel = TimeOfDay.fromDateTime(
                    log.timestamp.toLocal(),
                  ).format(context);
                  return Column(
                    children: [
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.timelapse_outlined),
                        title: Text(log.targetId),
                        subtitle: Text(
                          '${_surfaceLabel(log.surface)} · $timeLabel',
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                      ),
                      if (index != logs.length - 1)
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    ],
                  );
                }),
              ],
      ),
    );
  }
}
