import 'package:flutter/material.dart';

/// Reusable day selection widget with configurable "Daily" checkbox and 7-day grid.
/// Used by alarm and pre-sleep mode features for repeat schedules.
class DaySelector extends StatefulWidget {
  const DaySelector({
    super.key,
    required this.initialSelectedDays,
    required this.onDaysChanged,
    this.dailyLabel = 'Daily',
    this.dailyDescription,
    this.minSelectedDays = 0,
  }) : assert(
         minSelectedDays >= 0 && minSelectedDays <= 7,
         'minSelectedDays must be between 0 and 7',
       );

  final Set<int> initialSelectedDays; // 0=Sunday, 6=Saturday
  final ValueChanged<Set<int>> onDaysChanged;
  final String dailyLabel;
  final Widget? dailyDescription;
  final int minSelectedDays;

  @override
  State<DaySelector> createState() => _DaySelectorState();
}

class _DaySelectorState extends State<DaySelector> {
  late Set<int> _selectedDays;
  late bool _isDailySelected;

  @override
  void initState() {
    super.initState();
    _selectedDays = Set<int>.from(widget.initialSelectedDays);
    if (_selectedDays.length < widget.minSelectedDays) {
      _selectedDays = _fallbackDays();
    }
    _isDailySelected = _selectedDays.length == 7;
  }

  Set<int> _fallbackDays() {
    if (widget.minSelectedDays == 0) {
      return <int>{};
    }
    final fallback = <int>{};
    for (
      var day = 0;
      day < 7 && fallback.length < widget.minSelectedDays;
      day++
    ) {
      fallback.add(day);
    }
    if (fallback.isEmpty) {
      fallback.add(0);
    }
    return fallback;
  }

  void _notifyDaysChanged() {
    widget.onDaysChanged(Set<int>.from(_selectedDays));
  }

  void _handleDailyChanged(bool value) {
    setState(() {
      if (value) {
        // Select all days
        _isDailySelected = true;
        _selectedDays = {0, 1, 2, 3, 4, 5, 6};
      } else {
        // Clear all day selections when unchecking daily
        _isDailySelected = false;
        _selectedDays = <int>{};
      }
    });
    _notifyDaysChanged();
  }

  void _handleDayTapped(int index) {
    var updated = false;
    setState(() {
      final isSelected = _selectedDays.contains(index);
      if (isSelected) {
        if (_selectedDays.length <= widget.minSelectedDays) {
          return;
        }
        _selectedDays.remove(index);
        updated = true;
      } else {
        _selectedDays.add(index);
        updated = true;
      }
      _isDailySelected = _selectedDays.length == 7;
    });
    if (updated) {
      _notifyDaysChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Display order: M T W T F S S (Monday first)
    // Data model: 0=Sun, 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const displayOrder = [1, 2, 3, 4, 5, 6, 0]; // Mon-Sun

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: Text(widget.dailyLabel),
          subtitle: widget.dailyDescription,
          value: _isDailySelected,
          onChanged: (value) => _handleDailyChanged(value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(7, (index) {
            final dayIndex = displayOrder[index];
            final isSelected = _selectedDays.contains(dayIndex);
            return GestureDetector(
              onTap: () => _handleDayTapped(dayIndex),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    dayLetters[dayIndex],
                    style: TextStyle(
                      color: isSelected
                          ? Colors.black
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
