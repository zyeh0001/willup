import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// DaySelector widget for selecting days of week
/// Shows 7 day chips with tap to toggle
/// Visual indicator: dot above selected days (for multiple) OR full name (for single)
class DaySelector extends StatelessWidget {
  const DaySelector({
    super.key,
    required this.selectedDays,
    required this.onChanged,
  });

  final Set<int> selectedDays;
  final ValueChanged<Set<int>> onChanged;

  // Display order: M T W T F S S (Monday first)
  // Data model: 0=Sun, 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat
  static const List<int> _displayOrder = [1, 2, 3, 4, 5, 6, 0]; // Mon-Sun
  static const List<String> _dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  static const List<String> _dayNames = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  void _toggleDay(int day) {
    final newSelection = Set<int>.from(selectedDays);
    if (newSelection.contains(day)) {
      newSelection.remove(day);
    } else {
      newSelection.add(day);
    }
    onChanged(newSelection);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final dayIndex =
            _displayOrder[index]; // Map display position to actual day
        final isSelected = selectedDays.contains(dayIndex);

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : 4,
              right: index == 6 ? 0 : 4,
            ),
            child: GestureDetector(
              onTap: () => _toggleDay(dayIndex),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryA10
                      : AppColors.surfaceA30,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Dot indicator (shown when selected)
                    Container(
                      height: 4,
                      width: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected ? Colors.black : Colors.transparent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Day letter
                    Text(
                      _dayLetters[dayIndex],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.black : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
