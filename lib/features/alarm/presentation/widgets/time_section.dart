import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/time_picker.dart';

/// Time selection section for alarm setup.
/// Uses TimePicker shared widget and manages local time state.
class TimeSection extends StatelessWidget {
  const TimeSection({
    super.key,
    required this.selectedHour,
    required this.selectedMinute,
    required this.isAM,
    required this.onTimeChanged,
  });

  final int selectedHour; // 1-12
  final int selectedMinute; // 0-59
  final bool isAM;
  final void Function(int hour, int minute, bool isAM) onTimeChanged;

  @override
  Widget build(BuildContext context) {
    return TimePicker(
      initialHour: selectedHour,
      initialMinute: selectedMinute,
      initialIsAM: isAM,
      onTimeChanged: (value) {
        onTimeChanged(value.hour, value.minute, value.isAM);
      },
    );
  }
}
