import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/shared/widgets/overflow_menu_button.dart';

/// A list tile widget for displaying a mode in the modes list.
class ModeListTile extends StatelessWidget {
  const ModeListTile({
    super.key,
    required this.mode,
    required this.icon,
    required this.subtitle,
    required this.scheduleLabel,
    required this.scheduleEnabled,
    required this.isActive,
    required this.onTap,
    required this.onEdit,
    this.onDelete,
    this.onReset,
  });

  final Mode mode;
  final IconData icon;
  final String subtitle;
  final String scheduleLabel;
  final bool scheduleEnabled;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReset;

  Color _iconColorForMode(ModeType type) {
    switch (type) {
      case ModeType.preSleep:
        return const Color(0xFF9C7CF4); // Purple for sleep
      case ModeType.focus:
        return const Color(0xFF42A5F5); // Blue for focus
      case ModeType.custom:
        return AppColorsNew.brand; // Teal for custom
    }
  }

  Color _iconBgColorForMode(ModeType type) {
    switch (type) {
      case ModeType.preSleep:
        return const Color(0xFF2D1F4A); // Dark purple for sleep
      case ModeType.focus:
        return const Color(0xFF1A2D3D); // Dark blue for focus
      case ModeType.custom:
        return AppColorsNew.brand.withValues(alpha: 0.15);
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0 && minutes > 0) {
      return '$hours';
    } else if (hours > 0) {
      return '$hours';
    } else {
      return '$minutes';
    }
  }

  String _formatDurationUnit(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0 && minutes > 0) {
      return 'h ${minutes}m';
    } else if (hours > 0) {
      return 'h';
    } else {
      return ' min';
    }
  }

  String _getAudioLabel(Mode mode) {
    // External music takes priority
    if (mode.externalMusicSource != null) {
      return 'External music';
    }

    // White noise with a specific sound
    if (mode.whiteNoise && mode.whiteNoiseSound != null) {
      return _getSoundName(mode.whiteNoiseSound!);
    }

    // White noise enabled but no specific sound
    if (mode.whiteNoise) {
      return 'White noise';
    }

    return 'No audio';
  }

  String _getSoundName(AlarmSound sound) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentSecondary = theme.colorScheme.secondary;
    final iconColor = mode.type == ModeType.custom
        ? theme.colorScheme.primary
        : _iconColorForMode(mode.type);
    final iconBgColor = _iconBgColorForMode(mode.type);
    final mutedColor = AppColorsNew.foregroundMuted;
    final primaryColor = AppColorsNew.foreground;

    final bool hasRecurringSchedule =
        scheduleEnabled &&
        (mode.schedule.daily || mode.schedule.days.isNotEmpty);
    final bool hasOneTimeSchedule =
        scheduleEnabled &&
        !mode.schedule.daily &&
        mode.schedule.days.isEmpty;

    // Build feature list with active state
    final hasAudio = mode.whiteNoise || mode.externalMusicSource != null;
    final hasBlocking = mode.appBlockerEnabled && mode.blockedTargets.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColorsNew.surface100,
            AppColorsNew.surface75,
          ],
        ),
        borderRadius: AppTokens.radiusCardLg,
        border: Border.all(
          color: isActive
              ? accentSecondary.withValues(alpha: 0.6)
              : AppColorsNew.borderDefault.withValues(alpha: 0.7),
          width: AppTokens.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColorsNew.borderDefault.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: AppColorsNew.transparent,
        child: InkWell(
          borderRadius: AppTokens.radiusCardLg,
          onTap: onTap,
          hoverColor: AppColorsNew.surface200,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Active badge at top (if active)
                if (isActive) ...[
                  ModeActiveBadge(color: accentSecondary),
                  SizedBox(height: AppTokens.s3),
                ],

                // Main content row: Icon + Name/Duration + Menu
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Mode icon (rounded square)
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: iconBgColor,
                        borderRadius: BorderRadius.circular(AppTokens.rLg),
                      ),
                      child: Icon(
                        icon,
                        size: 32,
                        color: iconColor,
                      ),
                    ),
                    SizedBox(width: AppTokens.s3),

                    // Name and duration
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Mode name (large, same color as icon)
                          Text(
                            mode.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: iconColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          // Duration (smaller, with unit - same color)
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: _formatDuration(mode.duration),
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w400,
                                    color: primaryColor,
                                  ),
                                ),
                                TextSpan(
                                  text: _formatDurationUnit(mode.duration),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Three-dot menu
                    OverflowMenuButton(
                      items: [
                        const OverflowMenuItem(
                          value: 'edit',
                          label: 'Edit',
                        ),
                        if (onReset != null)
                          const OverflowMenuItem(
                            value: 'reset',
                            label: 'Reset',
                          ),
                        if (onDelete != null)
                          const OverflowMenuItem(
                            value: 'delete',
                            label: 'Delete',
                          ),
                      ],
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEdit();
                        } else if (value == 'delete') {
                          onDelete?.call();
                        } else if (value == 'reset') {
                          onReset?.call();
                        }
                      },
                    ),
                  ],
                ),

                // Schedule row: Days indicator + time on the right for recurring schedules.
                if (hasRecurringSchedule) ...[
                  SizedBox(height: AppTokens.s3),
                  Row(
                    children: [
                      ModeDaySelector(
                        schedule: mode.schedule,
                        enabled: scheduleEnabled,
                        activeColor: accentSecondary,
                        inactiveColor: mutedColor,
                      ),
                      if (scheduleLabel.isNotEmpty) ...[
                        SizedBox(width: AppTokens.s3),
                        Text(
                          scheduleLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColorsNew.foregroundLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                if (hasOneTimeSchedule && scheduleLabel.isNotEmpty) ...[
                  SizedBox(height: AppTokens.s3),
                  Text(
                    scheduleLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColorsNew.foregroundLight,
                    ),
                  ),
                ],

                SizedBox(height: AppTokens.s3),

                // Settings badges row (STRICT first, then audio, then app block)
                Wrap(
                  spacing: AppTokens.s2,
                  runSpacing: AppTokens.s2,
                  children: [
                    if (mode.strictMode)
                      const ModeSettingBadge(
                        icon: Icons.lock,
                        label: 'Strict',
                        color: AppColorsNew.warning,
                      ),
                    if (hasAudio)
                      ModeSettingBadge(
                        icon: Icons.music_note,
                        label: _getAudioLabel(mode),
                        color: AppColorsNew.foregroundLight,
                      ),
                    if (hasBlocking)
                      ModeSettingBadge(
                        icon: Icons.block,
                        label: '${mode.blockedTargets.length} blocked',
                        color: AppColorsNew.foregroundLight,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small badge showing a mode setting (e.g., "Strict", audio type, blocked apps).
class ModeSettingBadge extends StatelessWidget {
  const ModeSettingBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.s2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTokens.rFull),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: AppTokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: AppTokens.fontXs,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// An animated badge showing that a mode session is currently active.
class ModeActiveBadge extends StatefulWidget {
  const ModeActiveBadge({super.key, required this.color});

  final Color color;

  @override
  State<ModeActiveBadge> createState() => _ModeActiveBadgeState();
}

class _ModeActiveBadgeState extends State<ModeActiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.s2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTokens.rFull),
        border: Border.all(
          color: widget.color.withValues(alpha: 0.6),
          width: AppTokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final scale = 0.8 + (_pulse.value * 0.4);
              final opacity = 0.6 + (_pulse.value * 0.4);
              return Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(AppTokens.rFull),
              ),
            ),
          ),
          SizedBox(width: AppTokens.s1),
          Text(
            'ACTIVE',
            style: theme.textTheme.labelSmall?.copyWith(
              color: widget.color,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact day selector showing MTWTFSS for mode schedules.
class ModeDaySelector extends StatelessWidget {
  const ModeDaySelector({
    super.key,
    required this.schedule,
    required this.enabled,
    required this.activeColor,
    required this.inactiveColor,
  });

  final ModeSchedule schedule;
  final bool enabled;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    // Display order: M T W T F S S (Monday first)
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const displayOrder = [1, 2, 3, 4, 5, 6, 0]; // Mon-Sun
    const double daySize = AppTokens.s7;

    final Set<int> selectedDays;
    if (!enabled) {
      selectedDays = const <int>{};
    } else if (schedule.daily) {
      selectedDays = {0, 1, 2, 3, 4, 5, 6};
    } else {
      selectedDays = schedule.days.toSet();
    }

    final dayBackground = enabled
        ? AppColorsNew.surface100.withValues(alpha: 0.55)
        : AppColorsNew.surface100.withValues(alpha: 0.35);
    final inactiveBorder = enabled
        ? AppColorsNew.foregroundMuted.withValues(alpha: 0.5)
        : inactiveColor;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (index) {
        final dayIndex = displayOrder[index];
        final isSelected = selectedDays.contains(dayIndex);

        return Padding(
          padding: EdgeInsets.only(right: index < 6 ? AppTokens.s1 : 0),
          child: Container(
            width: daySize,
            height: daySize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.1)
                  : dayBackground,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? activeColor : inactiveBorder,
                width: AppTokens.borderWidth,
              ),
            ),
            child: Text(
              dayLetters[dayIndex],
              style: TextStyle(
                fontSize: AppTokens.fontSm,
                color: isSelected ? activeColor : inactiveColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }),
    );
  }
}
