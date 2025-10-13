import 'package:flutter/material.dart';
import 'package:willup/shared/widgets/hour_picker.dart';
import 'package:willup/shared/widgets/minute_picker.dart';

/// Callback type for time changes
typedef TimePickerValue = ({
  int hour, // 1-12
  int minute, // 0-59
  bool isAM, // true for AM, false for PM
});

/// Reusable time selection widget with hour/minute wheel scrollers and AM/PM toggle.
/// Used by alarm, pre-sleep mode, and study mode features.
///
/// Utilizes HourPicker and MinutePicker components for modular time selection.
class TimePicker extends StatefulWidget {
  const TimePicker({
    super.key,
    required this.initialHour,
    required this.initialMinute,
    required this.initialIsAM,
    required this.onTimeChanged,
    this.height = 200,
    this.itemExtent = 60,
    this.diameterRatio = 2.5,
    this.selectedFontSize = 32,
    this.unselectedFontSize = 24,
  });

  final int initialHour; // 1-12
  final int initialMinute; // 0-59
  final bool initialIsAM; // true for AM, false for PM
  final ValueChanged<TimePickerValue> onTimeChanged;
  final double height;
  final double itemExtent;
  final double diameterRatio;
  final double selectedFontSize;
  final double unselectedFontSize;

  @override
  State<TimePicker> createState() => _TimePickerState();
}

class _TimePickerState extends State<TimePicker> {
  late int _selectedHour;
  late int _selectedMinute;
  late bool _isAM;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialHour;
    _selectedMinute = widget.initialMinute;
    _isAM = widget.initialIsAM;
  }

  void _notifyTimeChanged() {
    widget.onTimeChanged((
      hour: _selectedHour,
      minute: _selectedMinute,
      isAM: _isAM,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Hour Picker
          HourPicker(
            initialHour: _selectedHour,
            onHourChanged: (hour) {
              setState(() {
                _selectedHour = hour;
              });
              _notifyTimeChanged();
            },
            itemExtent: widget.itemExtent,
            diameterRatio: widget.diameterRatio,
            selectedFontSize: widget.selectedFontSize,
            unselectedFontSize: widget.unselectedFontSize,
          ),

          const Text(
            ':',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),

          // Minute Picker
          MinutePicker(
            initialMinute: _selectedMinute,
            onMinuteChanged: (minute) {
              setState(() {
                _selectedMinute = minute;
              });
              _notifyTimeChanged();
            },
            itemExtent: widget.itemExtent,
            diameterRatio: widget.diameterRatio,
            selectedFontSize: widget.selectedFontSize,
            unselectedFontSize: widget.unselectedFontSize,
          ),

          const SizedBox(width: 16),

          // AM/PM Toggle
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAmPmButton('AM', _isAM),
              const SizedBox(height: 8),
              _buildAmPmButton('PM', !_isAM),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmPmButton(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isAM = label == 'AM';
        });
        _notifyTimeChanged();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.black
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
