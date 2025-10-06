import 'package:flutter/material.dart';

/// Reusable day selection widget with "Daily" checkbox and 7-day weekday grid.
/// Used by alarm and pre-sleep mode features for repeat schedules.
class DaySelector extends StatefulWidget {
  const DaySelector({
    super.key,
    required this.initialSelectedDays,
    required this.onDaysChanged,
  });

  final Set<int> initialSelectedDays; // 0=Sunday, 6=Saturday
  final ValueChanged<Set<int>> onDaysChanged;

  @override
  State<DaySelector> createState() => _DaySelectorState();
}

class _DaySelectorState extends State<DaySelector> {
  late Set<int> _selectedDays;
  late bool _isDailySelected;

  @override
  void initState() {
    super.initState();
    _selectedDays = Set.from(widget.initialSelectedDays);
    _isDailySelected = _selectedDays.length == 7;
  }

  void _notifyDaysChanged() {
    widget.onDaysChanged(Set.from(_selectedDays));
  }

  @override
  Widget build(BuildContext context) {
    final days = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: const Text('Daily'),
          value: _isDailySelected,
          onChanged: (value) {
            setState(() {
              _isDailySelected = value ?? false;
              if (_isDailySelected) {
                _selectedDays = {0, 1, 2, 3, 4, 5, 6};
              } else {
                _selectedDays.clear();
              }
            });
            _notifyDaysChanged();
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(7, (index) {
            final isSelected = _selectedDays.contains(index);
            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedDays.remove(index);
                    _isDailySelected = false;
                  } else {
                    _selectedDays.add(index);
                    if (_selectedDays.length == 7) {
                      _isDailySelected = true;
                    }
                  }
                });
                _notifyDaysChanged();
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    days[index],
                    style: TextStyle(
                      color: isSelected
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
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
