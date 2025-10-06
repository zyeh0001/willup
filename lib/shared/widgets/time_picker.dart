import 'package:flutter/material.dart';

/// Callback type for time changes
typedef TimePickerValue = ({
  int hour, // 1-12
  int minute, // 0-59
  bool isAM, // true for AM, false for PM
});

/// Reusable time selection widget with hour/minute wheel scrollers and AM/PM toggle.
/// Used by alarm, pre-sleep mode, and study mode features.
class TimePicker extends StatefulWidget {
  const TimePicker({
    super.key,
    required this.initialHour,
    required this.initialMinute,
    required this.initialIsAM,
    required this.onTimeChanged,
  });

  final int initialHour; // 1-12
  final int initialMinute; // 0-59
  final bool initialIsAM; // true for AM, false for PM
  final ValueChanged<TimePickerValue> onTimeChanged;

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
      height: 200,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Hour Picker
          SizedBox(
            width: 80,
            child: ListWheelScrollView.useDelegate(
              itemExtent: 50,
              diameterRatio: 1.5,
              physics: const FixedExtentScrollPhysics(),
              controller: FixedExtentScrollController(
                initialItem: _selectedHour - 1,
              ),
              onSelectedItemChanged: (index) {
                setState(() {
                  _selectedHour = (index % 12) + 1;
                });
                _notifyTimeChanged();
              },
              childDelegate: ListWheelChildBuilderDelegate(
                builder: (context, index) {
                  final hour = (index % 12) + 1;
                  final isSelected = hour == _selectedHour;
                  return Center(
                    child: Text(
                      hour.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: isSelected ? 32 : 24,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  );
                },
                childCount: 120, // Infinite scroll
              ),
            ),
          ),

          const Text(
            ':',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),

          // Minute Picker
          SizedBox(
            width: 80,
            child: ListWheelScrollView.useDelegate(
              itemExtent: 50,
              diameterRatio: 1.5,
              physics: const FixedExtentScrollPhysics(),
              controller: FixedExtentScrollController(
                initialItem: _selectedMinute,
              ),
              onSelectedItemChanged: (index) {
                setState(() {
                  _selectedMinute = index % 60;
                });
                _notifyTimeChanged();
              },
              childDelegate: ListWheelChildBuilderDelegate(
                builder: (context, index) {
                  final minute = index % 60;
                  final isSelected = minute == _selectedMinute;
                  return Center(
                    child: Text(
                      minute.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: isSelected ? 32 : 24,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  );
                },
                childCount: 600, // Infinite scroll
              ),
            ),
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
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
