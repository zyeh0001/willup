import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Primary action buttons for the mode session screen.
///
/// Displays pause, stop, and mute buttons based on session state:
/// - Pause/Stop buttons hidden in strict mode
/// - Mute button always visible
/// - Icon-based, minimal design
/// - Supports compact mode for landscape orientation
class SessionControlBar extends StatelessWidget {
  const SessionControlBar({
    super.key,
    required this.canPause,
    required this.canStop,
    required this.isPaused,
    required this.showMute,
    required this.isMuted,
    this.onPause,
    this.onStop,
    this.onMute,
    this.isCompact = false,
    this.muteLabel = 'Mute',
    this.unmuteLabel = 'Unmute',
  });

  final bool canPause;
  final bool canStop;
  final bool isPaused;
  final bool showMute;
  final bool isMuted;
  final VoidCallback? onPause;
  final VoidCallback? onStop;
  final VoidCallback? onMute;
  final bool isCompact;
  final String muteLabel;
  final String unmuteLabel;

  @override
  Widget build(BuildContext context) {
    // Use reduced padding in compact mode (landscape)
    final double padding = isCompact ? 12 : 24;
    final double spacing = isCompact ? 16 : 24;

    return Padding(
      padding: EdgeInsets.all(padding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: _buildButtons(spacing),
      ),
    );
  }

  List<Widget> _buildButtons(double spacing) {
    final List<Widget> buttons = [];
    void addButton(Widget button) {
      if (buttons.isNotEmpty) {
        buttons.add(SizedBox(width: spacing));
      }
      buttons.add(button);
    }

    if (canPause) {
      addButton(
        _ControlButton(
          icon: isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          onPressed: onPause,
          label: isPaused ? 'Resume' : 'Pause',
          isCompact: isCompact,
        ),
      );
    }
    if (canStop) {
      addButton(
        _ControlButton(
          icon: Icons.stop_rounded,
          onPressed: onStop,
          label: 'Stop',
          isDestructive: true,
          isCompact: isCompact,
        ),
      );
    }
    if (showMute) {
      addButton(
        _ControlButton(
          icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          onPressed: onMute,
          label: isMuted ? unmuteLabel : muteLabel,
          isCompact: isCompact,
        ),
      );
    }
    return buttons;
  }
}

/// Individual control button with icon and label.
class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    this.onPressed,
    this.isDestructive = false,
    this.isCompact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isDestructive;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonColor =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.primary;

    // Use smaller sizes in compact mode
    final double iconSize = isCompact ? 24 : 28;
    final double buttonPadding = isCompact ? 12 : 16;
    final double labelSpacing = isCompact ? 4 : 8;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          onPressed: onPressed,
          icon: Icon(icon, size: iconSize),
          iconSize: iconSize,
          style: IconButton.styleFrom(
            backgroundColor: buttonColor.withValues(alpha: 0.2),
            foregroundColor: buttonColor,
            padding: EdgeInsets.all(buttonPadding),
          ),
        ),
        SizedBox(height: labelSpacing),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.surfaceA60,
            fontSize: isCompact ? 11 : 12,
          ),
        ),
      ],
    );
  }
}
