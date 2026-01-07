import 'package:flutter/material.dart';

/// Reusable minute picker widget with iOS-style wheel scroller.
/// Displays minutes in 00-59 format with customizable styling.
class MinutePicker extends StatelessWidget {
  const MinutePicker({
    super.key,
    required this.initialMinute,
    required this.onMinuteChanged,
    this.itemExtent = 60,
    this.diameterRatio = 2.5,
    this.width = 80,
    this.selectedFontSize = 32,
    this.unselectedFontSize = 24,
  }) : assert(
         initialMinute >= 0 && initialMinute <= 59,
         'initialMinute must be between 0 and 59',
       );

  final int initialMinute; // 0-59
  final ValueChanged<int> onMinuteChanged;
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
              initialMinute + 300, // Add offset for bidirectional scrolling
        ),
        onSelectedItemChanged: (index) {
          final minute = index % 60;
          onMinuteChanged(minute);
        },
        childDelegate: ListWheelChildBuilderDelegate(
          builder: (context, index) {
            final minute = index % 60;
            final isSelected = minute == initialMinute;
            return Center(
              child: Text(
                minute.toString().padLeft(2, '0'),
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
          childCount: 600, // Infinite scroll (10 cycles of 60 minutes)
        ),
      ),
    );
  }
}
