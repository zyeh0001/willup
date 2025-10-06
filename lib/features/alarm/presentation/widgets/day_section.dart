import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/day_selector.dart';

/// Day selection section for alarm repeat schedule.
/// Uses DaySelector shared widget and manages day selection state.
class DaySection extends StatelessWidget {
  const DaySection({
    super.key,
    required this.selectedDays,
    required this.onDaysChanged,
  });

  final Set<int> selectedDays; // 0=Sunday, 6=Saturday
  final ValueChanged<Set<int>> onDaysChanged;

  @override
  Widget build(BuildContext context) {
    return DaySelector(
      initialSelectedDays: selectedDays,
      onDaysChanged: onDaysChanged,
    );
  }
}
