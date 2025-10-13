import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:willup/features/alarm/models/time_local.dart';

/// TimePickerModal bottom sheet for selecting time
/// Uses CupertinoTimerPicker for iOS-style time selection
class TimePickerModal extends StatefulWidget {
  const TimePickerModal({super.key, required this.initialTime});

  final TimeLocal initialTime;

  @override
  State<TimePickerModal> createState() => _TimePickerModalState();

  /// Show the time picker modal and return selected TimeLocal
  static Future<TimeLocal?> show(
    BuildContext context, {
    required TimeLocal initialTime,
  }) {
    return showModalBottomSheet<TimeLocal>(
      context: context,
      showDragHandle: true,
      builder: (context) => TimePickerModal(initialTime: initialTime),
    );
  }
}

class _TimePickerModalState extends State<TimePickerModal> {
  late int _selectedHour;
  late int _selectedMinute;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialTime.hour;
    _selectedMinute = widget.initialTime.minute;
  }

  void _onSave() {
    final timeLocal = TimeLocal(hour: _selectedHour, minute: _selectedMinute);
    Navigator.of(context).pop(timeLocal);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title
            Text(
              'Select Time',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // Time picker
            SizedBox(
              height: 216,
              child: CupertinoTimerPicker(
                mode: CupertinoTimerPickerMode.hm,
                initialTimerDuration: Duration(
                  hours: _selectedHour,
                  minutes: _selectedMinute,
                ),
                onTimerDurationChanged: (duration) {
                  setState(() {
                    _selectedHour = duration.inHours;
                    _selectedMinute = duration.inMinutes.remainder(60);
                  });
                },
              ),
            ),
            const SizedBox(height: 16),
            // Save button
            FilledButton(onPressed: _onSave, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
