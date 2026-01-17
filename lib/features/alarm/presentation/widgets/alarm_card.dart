import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/shared/utils/date_time_utils.dart';
import 'package:willup/shared/widgets/overflow_menu_button.dart';

class _MissionDisplay {
  const _MissionDisplay({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;
}

/// AlarmCard displays a single alarm with time, name, days, and controls
///
/// Uses design tokens for consistent styling:
/// - 12px border radius
/// - 1px border with borderDefault color
/// - 0 elevation
/// - Token-based padding and colors
class AlarmCard extends StatelessWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
    this.isInProgress = false,
    this.onDuplicate,
    this.onDelete,
  });

  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final bool isInProgress;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  /// Format days display: Single day = "SUN", multiple = M•T•W with dots above selected
  String _formatDays() {
    return alarm.recurrence.when(
      oneTime: (dateLocal) {
        // One-time alarm - check if alarm time has passed today
        final now = DateTime.now();
        final alarmTimeToday = DateTime(
          now.year,
          now.month,
          now.day,
          alarm.timeLocal.hour,
          alarm.timeLocal.minute,
        );

        // If alarm time has passed today, it will ring tomorrow
        if (alarmTimeToday.isBefore(now)) {
          return 'Tomorrow';
        } else {
          return 'Today';
        }
      },
      weekly: (days) {
        if (days.isEmpty) return 'No days';

        if (days.length == 1) {
          // Single day: show full name
          return DateTimeUtils.getDayName(days.first);
        }

        // Return empty string - will use custom widget instead
        return '';
      },
    );
  }

  Widget _buildDaysWidget(
    BuildContext context,
    Set<int> selectedDays, {
    required bool isEnabled,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    // Display order: M T W T F S S (Monday first)
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const displayOrder = [1, 2, 3, 4, 5, 6, 0]; // Mon-Sun
    const double daySize = AppTokens.s7;
    final dayBackground = isEnabled
        ? AppColorsNew.surface100.withValues(alpha: 0.55)
        : AppColorsNew.surface100.withValues(alpha: 0.35);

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
                color: isSelected ? activeColor : inactiveColor,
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

  String _missionTitle() {
    return 'Wake up Missions';
  }

  _MissionDisplay _missionDisplay(MissionRequirement mission) {
    return mission.when(
      selfie: (requireMirror, successThreshold, inactivityTimeoutSeconds) =>
          const _MissionDisplay(
            icon: Icons.camera_alt,
            color: AppColorsNew.missionSelfie,
            label: 'Selfie',
          ),
      shape: (eligibleShapes, passingScore, inactivityTimeoutSeconds) =>
          const _MissionDisplay(
            icon: Icons.brush,
            color: AppColorsNew.missionShape,
            label: 'Draw',
          ),
      shake: (targetCount, inactivityTimeoutSeconds, sensitivity) =>
          const _MissionDisplay(
            icon: Icons.vibration,
            color: AppColorsNew.missionShake,
            label: 'Shake',
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hour = alarm.timeLocal.hour;
    final minute = alarm.timeLocal.minute;
    final period = hour < 12 ? 'AM' : 'PM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final timeText =
        '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    final hasMenu = onDuplicate != null || onDelete != null;
    final isEnabled = alarm.enabled;
    final mutedColor = AppColorsNew.foregroundMuted.withValues(
      alpha: isEnabled ? 1 : 0.7,
    );
    final accentPrimary = theme.colorScheme.primary;
    final accentSecondary = theme.colorScheme.secondary;
    final primaryColor = AppColorsNew.foreground.withValues(
      alpha: isEnabled ? 1 : 0.6,
    );
    final brandColor = accentPrimary.withValues(
      alpha: isEnabled ? 0.9 : 0.45,
    );
    final inProgressColor = isEnabled ? accentSecondary : mutedColor;
    final activeDayColor = isEnabled ? accentSecondary : mutedColor;
    final dividerColor = AppColorsNew.borderDefault.withValues(
      alpha: isEnabled ? 0.25 : 0.12,
    );
    final inactiveDayBorder = isEnabled
        ? AppColorsNew.foregroundMuted.withValues(alpha: 0.5)
        : mutedColor;
    const cardRadius = AppTokens.radiusCardLg;
    final missionDisplays = alarm.missions.map(_missionDisplay).toList();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColorsNew.surface100.withValues(alpha: isEnabled ? 1 : 0.75),
            AppColorsNew.surface75.withValues(alpha: isEnabled ? 1 : 0.75),
          ],
        ),
        borderRadius: cardRadius,
        border: Border.all(
          color: AppColorsNew.borderDefault.withValues(
            alpha: isEnabled ? 0.7 : 0.35,
          ),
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
          borderRadius: cardRadius,
          onTap: onTap,
          hoverColor: AppColorsNew.surface200,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.s4,
              AppTokens.s4,
              AppTokens.s4,
              AppTokens.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: name or time aligned with toggle
                if (alarm.label.trim().isNotEmpty) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                alarm.label.toUpperCase(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: brandColor,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.6,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isInProgress) ...[
                              SizedBox(width: AppTokens.s2),
                              _InProgressChip(color: inProgressColor),
                            ],
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: alarm.enabled,
                        onChanged: onToggle,
                      ),
                    ],
                  ),

                  RichText(
                    text: TextSpan(
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: primaryColor,
                        fontSize: AppTokens.fontDisplay,
                      ),
                      children: [
                        TextSpan(text: timeText),
                        TextSpan(
                          text: ' $period',
                          style: TextStyle(
                            fontSize: AppTokens.fontSm,
                            color: mutedColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: RichText(
                                text: TextSpan(
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w400,
                                        color: primaryColor,
                                        fontSize: AppTokens.fontDisplay,
                                      ),
                                  children: [
                                    TextSpan(text: timeText),
                                    TextSpan(
                                      text: ' $period',
                                      style: TextStyle(
                                        fontSize: AppTokens.fontSm,
                                        color: mutedColor,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (isInProgress) ...[
                              SizedBox(width: AppTokens.s2),
                              _InProgressChip(color: inProgressColor),
                            ],
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: alarm.enabled,
                        onChanged: onToggle,
                      ),
                    ],
                  ),
                ],
                SizedBox(height: AppTokens.s3),
                alarm.recurrence.when(
                  oneTime: (dateLocal) => Text(
                    _formatDays(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: mutedColor,
                    ),
                  ),
                  weekly: (days) {
                    if (days.isEmpty || days.length == 1) {
                      return Text(
                        _formatDays(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: mutedColor,
                        ),
                      );
                    }
                    return _buildDaysWidget(
                      context,
                      days,
                      isEnabled: isEnabled,
                      activeColor: activeDayColor,
                      inactiveColor: inactiveDayBorder,
                    );
                  },
                ),
                SizedBox(height: AppTokens.s2),
                if (missionDisplays.isNotEmpty)
                  Container(height: AppTokens.borderWidth, color: dividerColor),
                if (missionDisplays.isNotEmpty) SizedBox(height: AppTokens.s3),
                if (missionDisplays.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _missionTitle(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: mutedColor,
                                letterSpacing: 0.8,
                              ),
                            ),
                            SizedBox(height: AppTokens.s1),
                            Row(
                              children: missionDisplays
                                  .map(
                                    (mission) => Padding(
                                      padding: const EdgeInsets.only(
                                        right: AppTokens.s1,
                                      ),
                                      child: Container(
                                        width: AppTokens.s5,
                                        height: AppTokens.s5,
                                        decoration: BoxDecoration(
                                          color:
                                              (isEnabled
                                                      ? mission.color
                                                      : mutedColor)
                                                  .withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          mission.icon,
                                          size: AppTokens.iconSm,
                                          color: isEnabled
                                              ? mission.color
                                              : mutedColor,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                      if (hasMenu)
                        OverflowMenuButton(
                          items: [
                            if (onDuplicate != null)
                              const OverflowMenuItem(
                                value: 'duplicate',
                                label: 'Duplicate',
                              ),
                            if (onDelete != null)
                              const OverflowMenuItem(
                                value: 'delete',
                                label: 'Delete',
                              ),
                          ],
                          onSelected: (value) {
                            if (value == 'duplicate') {
                              onDuplicate?.call();
                            } else if (value == 'delete') {
                              onDelete?.call();
                            }
                          },
                        ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'No missions set',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: mutedColor,
                          ),
                        ),
                      ),
                      if (hasMenu)
                        OverflowMenuButton(
                          items: [
                            if (onDuplicate != null)
                              const OverflowMenuItem(
                                value: 'duplicate',
                                label: 'Duplicate',
                              ),
                            if (onDelete != null)
                              const OverflowMenuItem(
                                value: 'delete',
                                label: 'Delete',
                              ),
                          ],
                          onSelected: (value) {
                            if (value == 'duplicate') {
                              onDuplicate?.call();
                            } else if (value == 'delete') {
                              onDelete?.call();
                            }
                          },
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

class _InProgressChip extends StatefulWidget {
  const _InProgressChip({required this.color});

  final Color color;

  @override
  State<_InProgressChip> createState() => _InProgressChipState();
}

class _InProgressChipState extends State<_InProgressChip>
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
            'In progress',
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
