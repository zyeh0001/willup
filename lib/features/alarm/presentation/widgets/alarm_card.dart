import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/shared/widgets/overflow_menu_button.dart';

/// AlarmCard displays a single alarm with time, name, days, and controls
class AlarmCard extends StatelessWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
    this.onDuplicate,
    this.onDelete,
  });

  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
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
          return _dayNameFull(days.first);
        }

        // Return empty string - will use custom widget instead
        return '';
      },
    );
  }

  Widget _buildDaysWidget(BuildContext context, Set<int> selectedDays) {
    // Display order: M T W T F S S (Monday first)
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const displayOrder = [1, 2, 3, 4, 5, 6, 0]; // Mon-Sun

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (index) {
        final dayIndex = displayOrder[index];
        final isSelected = selectedDays.contains(dayIndex);

        return Padding(
          padding: EdgeInsets.only(right: index < 6 ? 4 : 0),
          child: Text(
            dayLetters[dayIndex],
            style: TextStyle(
              fontSize: 12,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : AppColors.surfaceA60,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        );
      }),
    );
  }

  String _dayNameFull(int weekday) {
    switch (weekday) {
      case 0:
        return 'Sunday';
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Left: Name, Time, and Days
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name (top, smaller font) - only show if not empty
                    if (alarm.label.trim().isNotEmpty) ...[
                      Text(
                        alarm.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.onInfo,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                    ],
                    // Time (large)
                    Text(
                      alarm.timeLocal.format(),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.onInfo,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Days
                    alarm.recurrence.when(
                      oneTime: (dateLocal) => Text(
                        _formatDays(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.surfaceA60,
                        ),
                      ),
                      weekly: (days) {
                        if (days.isEmpty || days.length == 1) {
                          return Text(
                            _formatDays(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.surfaceA60,
                            ),
                          );
                        }
                        // Multiple days: show custom widget with primary color
                        return _buildDaysWidget(context, days);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Right: Toggle and menu
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onDuplicate != null || onDelete != null)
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
                  Switch.adaptive(value: alarm.enabled, onChanged: onToggle),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
