import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/shared/widgets/primary_button.dart';

/// TimePickerModal bottom sheet for selecting time
/// Uses CupertinoDatePicker in time mode for iOS-style time selection
/// with infinite bidirectional scrolling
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
  late bool _isAM;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _amPmController;

  @override
  void initState() {
    super.initState();
    final hour24 = widget.initialTime.hour;
    _selectedMinute = widget.initialTime.minute;

    // Convert 24-hour to 12-hour format
    _isAM = hour24 < 12;
    _selectedHour = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);

    // Initialize scroll controllers with infinite scroll offset
    // Use a large offset to enable scrolling in both directions
    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1 + 1200, // Add offset for bidirectional scrolling
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute + 1200, // Add offset for bidirectional scrolling
    );
    _amPmController = FixedExtentScrollController(
      initialItem: _isAM ? 0 : 1,
    );
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _amPmController.dispose();
    super.dispose();
  }

  void _onSave() {
    // Convert 12-hour format back to 24-hour
    int hour24 = _selectedHour;
    if (_selectedHour == 12) {
      hour24 = _isAM ? 0 : 12;
    } else {
      hour24 = _isAM ? _selectedHour : _selectedHour + 12;
    }

    final timeLocal = TimeLocal(hour: hour24, minute: _selectedMinute);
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
            // Time picker with separate hour, minute, and AM/PM pickers
            SizedBox(
              height: 216,
              child: Row(
                children: [
                  // Hour picker (1-12)
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: _hourController,
                      looping: true, // Enable infinite scroll
                      itemExtent: 32,
                      onSelectedItemChanged: (int index) {
                        setState(() {
                          _selectedHour = (index % 12) + 1;
                        });
                      },
                      children: List<Widget>.generate(12, (int index) {
                        final hour = index + 1;
                        return Center(
                          child: Text(
                            hour.toString().padLeft(2, '0'),
                            style: const TextStyle(fontSize: 22),
                          ),
                        );
                      }),
                    ),
                  ),
                  // Separator
                  const Text(
                    ':',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  // Minute picker (0-59)
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: _minuteController,
                      looping: true, // Enable infinite scroll
                      itemExtent: 32,
                      onSelectedItemChanged: (int index) {
                        setState(() {
                          _selectedMinute = index % 60;
                        });
                      },
                      children: List<Widget>.generate(60, (int index) {
                        return Center(
                          child: Text(
                            index.toString().padLeft(2, '0'),
                            style: const TextStyle(fontSize: 22),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // AM/PM picker
                  SizedBox(
                    width: 60,
                    child: CupertinoPicker(
                      scrollController: _amPmController,
                      itemExtent: 32,
                      onSelectedItemChanged: (int index) {
                        setState(() {
                          _isAM = index == 0;
                        });
                      },
                      children: const [
                        Center(
                          child: Text('AM', style: TextStyle(fontSize: 18)),
                        ),
                        Center(
                          child: Text('PM', style: TextStyle(fontSize: 18)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Save', onPressed: _onSave),
          ],
        ),
      ),
    );
  }
}
