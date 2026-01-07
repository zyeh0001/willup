import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/sleep_timer/providers/sleep_timer_provider.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer_controller.dart';
import 'package:willup/features/sleep_timer/presentation/widgets/rounded_timer_display.dart';
import 'package:willup/features/sleep_timer/services/media_controller_service.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/sound_picker_modal.dart';
import 'package:willup/shared/widgets/primary_button.dart';

/// Sleep Timer page with idle and active states
///
/// Single-page design that shows configuration UI in idle state
/// and countdown/controls in active state.
class SleepTimerPage extends ConsumerWidget {
  const SleepTimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final controller = ref.read(sleepTimerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.surfaceA10,
      appBar: AppBar(title: const Text('Sleep timer')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                _buildMusicSelection(context, ref, timer.isActive),
                const SizedBox(height: 24),
                Center(
                  child: RoundedTimerDisplay(
                    duration: timer.duration,
                    remaining: timer.remaining,
                    progress: timer.progress,
                    isActive: timer.isActive,
                    enabled: !timer.isActive,
                    onTap: () => _showDurationPicker(context, ref),
                    onDurationDragged: (newDuration) {
                      controller.setDuration(newDuration);
                    },
                  ),
                ),
                const SizedBox(height: 18),
                Center(child: _buildSleepAnimation(timer.isActive)),
                const SizedBox(height: 24),
                Center(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 14,
                      ),
                      side: BorderSide(
                        color: timer.isActive
                            ? AppColors.danger
                            : AppColors.primaryA10,
                        width: 2,
                      ),
                      foregroundColor: timer.isActive
                          ? AppColors.danger
                          : AppColors.primaryA10,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () =>
                        _handlePlayStopTap(context, controller, timer.isActive),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(timer.isActive ? Icons.stop : Icons.play_arrow),
                        const SizedBox(width: 8),
                        Text(
                          timer.isActive ? 'Stop' : 'Start',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds music selection option cards
  Widget _buildMusicSelection(
    BuildContext context,
    WidgetRef ref,
    bool isActive,
  ) {
    final timer = ref.watch(sleepTimerProvider);
    final useWhiteNoise = timer.playWhiteNoise;
    final subtitle = useWhiteNoise
        ? (timer.whiteNoiseSound != null
              ? _getSoundName(timer.whiteNoiseSound!)
              : 'Tap to choose a sound')
        : 'Use external music';

    return Column(
      children: [
        Opacity(
          opacity: isActive ? 0.5 : 1.0,
          child: OptionCard(
            icon: Icons.music_note,
            title: 'Pick a relaxation source',
            subtitle: subtitle,
            trailing: Icon(
              useWhiteNoise ? Icons.radio_button_checked : Icons.library_music,
              color: AppColors.primaryA10,
            ),
            onTap: isActive ? null : () => _showRelaxationPicker(context, ref),
          ),
        ),
      ],
    );
  }

  /// Shows duration picker modal
  void _showDurationPicker(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(sleepTimerProvider.notifier);
    final currentDuration = ref.read(sleepTimerProvider).duration;

    Duration selected = currentDuration;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SizedBox(
          height: 280,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  'Sleep Timer Duration',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hm,
                  initialTimerDuration: selected,
                  onTimerDurationChanged: (value) {
                    selected = value;
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: PrimaryButton(
                    label: 'Save',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    controller.setDuration(selected);
  }

  /// Shows combined relaxation picker (external music + white noise sounds)
  void _showRelaxationPicker(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(sleepTimerProvider.notifier);
    final timer = ref.read(sleepTimerProvider);

    // Get initial sound or use a default white noise
    final initialSound =
        timer.whiteNoiseSound ??
        const AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/ocean_waves.mp3',
        );

    final result = await SoundPickerModal.show(
      context,
      initialSound: initialSound,
      initialVolume: timer.whiteNoiseVolume,
      type: SoundPickerType.whiteNoise,
      extraSectionTitle: 'Use External Music',
      extraOptions: const [
        SoundPickerExtraOption(
          title: 'Play from Spotify/YouTube/etc.',
          isInitiallySelected: false,
        ),
      ],
      onExtraOptionSaved: (_) {
        controller.setWhiteNoise(enabled: false, sound: null);
      },
      initialExternalSelected: !timer.playWhiteNoise,
    );

    if (result != null) {
      controller.setWhiteNoise(
        enabled: true,
        sound: result.sound,
        volume: result.volume,
      );
    }
  }

  /// Handles play/stop button tap
  void _handlePlayStopTap(
    BuildContext context,
    SleepTimerController controller,
    bool isActive,
  ) {
    if (isActive) {
      controller.stopTimer();
    } else {
      _ensureNotificationPermission(context).then((_) {
        controller.startTimer();
      });
    }
  }

  /// Gets display name for a sound
  String _getSoundName(dynamic sound) {
    // This is a placeholder - actual implementation would extract
    // the sound name from the AlarmSound object
    return sound.toString().split('/').last.replaceAll('.mp3', '');
  }

  Widget _buildSleepAnimation(bool isActive) {
    const double containerSize = 150;
    const double gifScale = 1.2; // 40% larger
    return SizedBox(
      width: containerSize,
      height: containerSize,
      child: isActive
          ? Transform.scale(
              scale: gifScale,
              child: Image.asset(
                'assets/sleepTimer/boredom-slept.gif',
                gaplessPlayback: true,
                width: containerSize,
                height: containerSize,
                fit: BoxFit.contain,
              ),
            )
          : Image.asset(
              'assets/sleepTimer/boredom-slept.png',
              gaplessPlayback: true,
              width: containerSize,
              height: containerSize,
              fit: BoxFit.contain,
            ),
    );
  }

  /// Ensures notification listener permission is acknowledged on Android
  Future<void> _ensureNotificationPermission(BuildContext context) async {
    final mediaController = MediaControllerService();
    if (!mediaController.isSupported) return;

    final hasPermission = await mediaController.hasNotificationPermission();
    if (hasPermission) return;
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceA20,
        title: const Text('Allow media control?'),
        content: const Text(
          'To stop external music apps when the sleep timer completes, please allow WillUp notification access.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: const Text('Continue'),
          ),
          TextButton(
            onPressed: () async {
              await mediaController.openNotificationPermissionSettings();
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
