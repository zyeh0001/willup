import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';

/// AlarmCard displays a single alarm with time, name, days, and controls
class AlarmCard extends StatelessWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
    this.onDelete,
  });

  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onDelete;

  /// Format days display: Single day = "SUN", multiple = M•T•W with dots above selected
  String _formatDays() {
    return alarm.recurrence.when(
      oneTime: (dateLocal) {
        // One-time alarm shows the date
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final alarmDate = DateTime(
          dateLocal.year,
          dateLocal.month,
          dateLocal.day,
        );

        if (alarmDate == today) {
          return 'Today';
        } else if (alarmDate == today.add(const Duration(days: 1))) {
          return 'Tomorrow';
        } else {
          // Format as "Mon, Jan 15"
          return '${_dayName(alarmDate.weekday % 7)}, ${_monthName(alarmDate.month)} ${alarmDate.day}';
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

  String _dayName(int weekday) {
    switch (weekday) {
      case 0:
        return 'Sun';
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      default:
        return '';
    }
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

  String _monthName(int month) {
    switch (month) {
      case 1:
        return 'Jan';
      case 2:
        return 'Feb';
      case 3:
        return 'Mar';
      case 4:
        return 'Apr';
      case 5:
        return 'May';
      case 6:
        return 'Jun';
      case 7:
        return 'Jul';
      case 8:
        return 'Aug';
      case 9:
        return 'Sep';
      case 10:
        return 'Oct';
      case 11:
        return 'Nov';
      case 12:
        return 'Dec';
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
                  if (onDelete != null)
                    PopupMenuButton<String>(
                      onSelected: (_) => onDelete?.call(),
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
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
