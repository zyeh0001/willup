import 'package:flutter/material.dart';

/// Reusable hour picker widget with iOS-style wheel scroller.
/// Displays hours in 12-hour format (1-12) with customizable styling.
class HourPicker extends StatelessWidget {
  const HourPicker({
    super.key,
    required this.initialHour,
    required this.onHourChanged,
    this.itemExtent = 60,
    this.diameterRatio = 2.5,
    this.width = 80,
    this.selectedFontSize = 32,
    this.unselectedFontSize = 24,
  }) : assert(
         initialHour >= 1 && initialHour <= 12,
         'initialHour must be between 1 and 12',
       );

  final int initialHour; // 1-12
  final ValueChanged<int> onHourChanged;
  final double itemExtent; // Height of each item
  final double diameterRatio; // Controls curvature (higher = less curve)
  final double width;
  final double selectedFontSize;
  final double unselectedFontSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: ListWheelScrollView.useDelegate(
        itemExtent: itemExtent,
        diameterRatio: diameterRatio,
        physics: const FixedExtentScrollPhysics(),
        controller: FixedExtentScrollController(
          initialItem:
              initialHour - 1 + 60, // Add offset for bidirectional scrolling
        ),
        onSelectedItemChanged: (index) {
          final hour = (index % 12) + 1;
          onHourChanged(hour);
        },
        childDelegate: ListWheelChildBuilderDelegate(
          builder: (context, index) {
            final hour = (index % 12) + 1;
            final isSelected = hour == initialHour;
            return Center(
              child: Text(
                hour.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontSize: isSelected ? selectedFontSize : unselectedFontSize,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
            );
          },
          childCount: 120, // Infinite scroll (10 cycles of 12 hours)
        ),
      ),
    );
  }
}
