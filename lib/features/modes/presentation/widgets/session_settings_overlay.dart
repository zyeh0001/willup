import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/sound_picker_modal.dart';

/// Settings icon overlay that opens a modal sheet with session controls.
///
/// Provides access to secondary settings:
/// - Do Not Disturb toggle
/// - White Noise toggle
///
/// Positioned in top-right corner, opens bottom sheet on tap.
/// The settings sheet watches state directly for real-time updates.
class SessionSettingsOverlay extends StatelessWidget {
  const SessionSettingsOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 16,
      right: 16,
      child: IconButton(
        icon: const Icon(Icons.settings_rounded),
        iconSize: 28,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surfaceA20,
          foregroundColor: AppColors.primaryA10,
        ),
        onPressed: () => _showSettingsSheet(context),
      ),
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceA20,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) => const _SettingsSheet(),
    );
  }
}

/// Bottom sheet content with session controls.
///
/// This widget watches the state providers directly to update in real-time.
class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Watch state directly for real-time updates
    final sessionState = ref.watch(modeSessionControllerProvider);
    final controller = ref.read(modeSessionControllerProvider.notifier);
    final mode = sessionState.mode;
    final bool doNotDisturbEnabled = sessionState.doNotDisturbActive ?? false;
    final bool? doNotDisturbAccessGranted =
        sessionState.doNotDisturbAccessGranted;

    // Get blocked targets
    final blockedApps =
        mode?.appBlocker.blockedTargets
            .where((t) => t.type == BlockedTargetType.app)
            .toList() ??
        [];
    final blockedWebsites =
        mode?.appBlocker.blockedTargets
            .where((t) => t.type == BlockedTargetType.website)
            .toList() ??
        [];
    final hasBlockedItems =
        blockedApps.isNotEmpty || blockedWebsites.isNotEmpty;

    final double maxSheetHeight = MediaQuery.of(context).size.height * 0.9;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Session Settings', style: theme.textTheme.titleLarge),
              const SizedBox(height: 24),

              OptionCard(
                icon: Icons.notifications_off_rounded,
                title: 'Do Not Disturb',
                subtitle: doNotDisturbAccessGranted == false
                    ? 'Permission required'
                    : 'Silence notifications',
                subtitleColor: AppColors.surfaceA60,
                trailing: Switch.adaptive(
                  value: doNotDisturbEnabled,
                  onChanged: doNotDisturbAccessGranted != false
                      ? (_) async {
                          await controller.toggleDoNotDisturb();
                        }
                      : null,
                ),
                onTap: doNotDisturbAccessGranted != false
                    ? () async {
                        await controller.toggleDoNotDisturb();
                      }
                    : null,
                margin: EdgeInsets.zero,
                backgroundColor: Colors.transparent,
                flat: true,
                contentPadding: EdgeInsets.zero,
              ),

              const Divider(height: 32),

              _AudioSettingsSection(mode: mode, controller: controller),

              // Blocked apps/websites list
              if (hasBlockedItems) ...[
                const Divider(height: 32),
                Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    leading: const Icon(Icons.shield_moon_outlined),
                    title: const Text('Blocked Items'),
                    subtitle: Text(
                      '${blockedApps.length} app${blockedApps.length == 1 ? '' : 's'}, '
                      '${blockedWebsites.length} website${blockedWebsites.length == 1 ? '' : 's'}',
                    ),
                    children: [
                      if (blockedApps.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 16,
                            top: 8,
                            bottom: 4,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Apps',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.surfaceA60,
                              ),
                            ),
                          ),
                        ),
                        ...blockedApps.map(
                          (app) => ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            leading: const Icon(Icons.phone_android, size: 20),
                            title: Text(app.id),
                            contentPadding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                            ),
                          ),
                        ),
                      ],
                      if (blockedWebsites.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.only(
                            left: 16,
                            top: blockedApps.isNotEmpty ? 12 : 8,
                            bottom: 4,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Websites',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.surfaceA60,
                              ),
                            ),
                          ),
                        ),
                        ...blockedWebsites.map(
                          (website) => ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            leading: const Icon(Icons.language, size: 20),
                            title: Text(website.id),
                            contentPadding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

enum _SessionAudioMode { none, whiteNoise, external }

class _AudioSettingsSection extends StatelessWidget {
  const _AudioSettingsSection({required this.mode, required this.controller});

  final Mode? mode;
  final ModeSessionController controller;

  @override
  Widget build(BuildContext context) {
    final Mode? resolvedMode = mode;
    if (resolvedMode == null) {
      return const SizedBox.shrink();
    }
    final _SessionAudioMode audioMode = _resolveAudioMode(resolvedMode);
    final bool hasAudio = audioMode != _SessionAudioMode.none;
    final String subtitle = _audioSubtitle(resolvedMode);

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionCard(
          icon: Icons.music_note_rounded,
          title: 'Audio',
          subtitle: subtitle,
          subtitleColor: AppColors.surfaceA60,
          trailing: Switch.adaptive(
            value: hasAudio,
            onChanged: (value) {
              unawaited(_handleSwitch(value, resolvedMode));
            },
          ),
          onTap: () {
            unawaited(_handleTap(context, resolvedMode, audioMode));
          },
          margin: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          flat: true,
          contentPadding: EdgeInsets.zero,
        ),
        if (resolvedMode.type == ModeType.preSleep && hasAudio)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(
              'Sleep mode behavior: Audio will automatically stop when the session ends.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _handleTap(
    BuildContext context,
    Mode mode,
    _SessionAudioMode audioMode,
  ) async {
    if (audioMode == _SessionAudioMode.none) {
      await _enableDefaultWhiteNoise(mode);
      return;
    }
    await _showAudioPicker(context, mode);
  }

  Future<void> _handleSwitch(bool value, Mode mode) async {
    if (!value) {
      await controller.updateAudioSettings(
        whiteNoise: false,
        clearWhiteNoiseSound: true,
        clearExternalMusicSource: true,
      );
      return;
    }
    await _enableDefaultWhiteNoise(mode);
  }

  Future<void> _enableDefaultWhiteNoise(Mode mode) async {
    final AlarmSound? fallback =
        mode.whiteNoiseSound ?? _defaultWhiteNoiseSound();
    if (fallback == null) {
      return;
    }
    await controller.updateAudioSettings(
      whiteNoise: true,
      whiteNoiseSound: fallback,
      whiteNoiseVolume: mode.whiteNoiseVolume,
      clearExternalMusicSource: true,
    );
  }

  Future<void> _showAudioPicker(BuildContext context, Mode mode) async {
    final AlarmSound? initialSound =
        mode.whiteNoiseSound ?? _defaultWhiteNoiseSound();
    if (initialSound == null) {
      return;
    }
    await SoundPickerModal.show(
      context,
      title: 'Audio',
      initialSound: initialSound,
      initialVolume: mode.whiteNoiseVolume,
      type: SoundPickerType.whiteNoise,
      autoApply: true,
      extraSectionTitle: 'Use External Music',
      extraOptions: const [
        SoundPickerExtraOption(title: 'Play from Spotify/YouTube/etc.'),
      ],
      initialExternalSelected: mode.externalMusicSource != null,
      onExtraOptionSaved: (_) {
        final AlarmSound placeholder =
            mode.externalMusicSource ??
            const AlarmSound.appAsset(assetPath: '', loop: true);
        unawaited(
          controller.updateAudioSettings(
            whiteNoise: false,
            clearWhiteNoiseSound: true,
            externalMusicSource: placeholder,
          ),
        );
      },
      onChanged: (result) {
        unawaited(
          controller.updateAudioSettings(
            whiteNoise: true,
            whiteNoiseSound: result.sound,
            whiteNoiseVolume: result.volume,
            clearExternalMusicSource: true,
          ),
        );
      },
    );
  }
}

_SessionAudioMode _resolveAudioMode(Mode mode) {
  if (mode.whiteNoise) {
    return _SessionAudioMode.whiteNoise;
  }
  if (mode.externalMusicSource != null) {
    return _SessionAudioMode.external;
  }
  return _SessionAudioMode.none;
}

String _audioSubtitle(Mode mode) {
  switch (_resolveAudioMode(mode)) {
    case _SessionAudioMode.none:
      return 'Play white noise or external music';
    case _SessionAudioMode.whiteNoise:
      final AlarmSound? current = mode.whiteNoiseSound;
      if (current == null) {
        return 'Tap to choose a sound';
      }
      return _getSoundName(current);
    case _SessionAudioMode.external:
      return 'Use external music';
  }
}

String _getSoundName(AlarmSound? sound) {
  if (sound == null) return 'None';

  return sound.when(
    systemRingtone: (ringtoneId, loop) => 'System sound',
    appAsset: (assetPath, loop) {
      final assetSounds = AppAssetSoundService.getWhiteNoiseSounds();
      final match = assetSounds
          .where((s) => s.assetPath == assetPath)
          .firstOrNull;
      return match?.title ?? 'App sound';
    },
    fileUri: (uri, loop) {
      final fileName = uri.split('/').last;
      return fileName.isNotEmpty ? fileName : 'Custom sound';
    },
  );
}

AlarmSound? _defaultWhiteNoiseSound() {
  final sounds = AppAssetSoundService.getWhiteNoiseSounds();
  if (sounds.isEmpty) {
    return null;
  }
  return AlarmSound.appAsset(assetPath: sounds.first.assetPath);
}
