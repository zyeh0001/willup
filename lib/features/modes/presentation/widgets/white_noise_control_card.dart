import 'package:flutter/material.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/white_noise_playback_controller.dart';

class WhiteNoiseControlCard extends StatelessWidget {
  const WhiteNoiseControlCard({
    super.key,
    required this.state,
    required this.onPlayPause,
    required this.onOpenPicker,
  });

  final WhiteNoisePlaybackState state;
  final VoidCallback onPlayPause;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = _soundLabel(state.sound);
    final bool enabled = state.canControl;
    final IconData icon = state.isPlaying
        ? Icons.pause_rounded
        : Icons.play_arrow_rounded;

    return Card(
      child: ListTile(
        leading: const Icon(Icons.music_note),
        title: const Text('White noise'),
        subtitle: secondary != null
            ? Text(
                secondary,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            : null,
        trailing: IconButton(
          onPressed: enabled ? onPlayPause : null,
          icon: Icon(icon),
        ),
        onTap: enabled ? onOpenPicker : null,
      ),
    );
  }

  String? _soundLabel(AlarmSound? sound) {
    return sound?.maybeWhen(
      systemRingtone: (id, loop) => 'System sound',
      appAsset: (assetPath, loop) => _humanize(assetPath),
      fileUri: (uri, loop) => 'Custom audio',
      orElse: () => null,
    );
  }

  String _humanize(String assetPath) {
    final filename = assetPath.split('/').last;
    final nameWithoutExtension = filename
        .replaceAll(RegExp(r'\..+$'), '')
        .replaceAll('-', ' ');
    return nameWithoutExtension.split('_').map(_titleCase).join(' ');
  }

  String _titleCase(String value) {
    if (value.isEmpty) {
      return value;
    }
    return value[0].toUpperCase() + value.substring(1);
  }
}
