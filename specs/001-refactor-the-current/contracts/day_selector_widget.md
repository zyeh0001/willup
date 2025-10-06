# Widget Contract: DaySelector

## Purpose
Reusable day selection widget with "Daily" checkbox and 7-day weekday grid. Used by alarm and pre-sleep mode features for repeat schedules.

## Widget API

### Constructor Props
```dart
DaySelector({
  Key? key,
  required Set<int> initialSelectedDays,  // 0=Sunday, 6=Saturday
  required ValueChanged<Set<int>> onDaysChanged,
})
```

## Behavior Specifications

### Day Selection Logic
- **Daily checkbox**: When checked, auto-selects all 7 days; when unchecked, clears all selections
- **Individual day buttons**: Circular buttons for Su/Mo/Tu/We/Th/Fr/Sa
- **Auto-daily detection**: When all 7 days manually selected, "Daily" checkbox auto-checks
- **Callback timing**: `onDaysChanged` invoked whenever selection changes (daily toggle or individual day)

### Visual States
- **Selected day button**: Circular white background, black text, bold font
- **Unselected day button**: Surface color background, onSurface color text, bold font
- **Daily checkbox**: Standard Material checkbox with "Daily" label

### Theme Integration (Constitutional Requirement)
- **Selected day background**: `Theme.of(context).colorScheme.primary` (NOT hardcoded white)
- **Selected day text**: `Theme.of(context).colorScheme.onPrimary`
- **Unselected day background**: `Theme.of(context).colorScheme.surface`
- **Unselected day text**: `Theme.of(context).colorScheme.onSurface`
- **Checkbox**: Uses theme's checkbox colors
- **NO hardcoded Colors.white or Colors.black**

### Layout
- Daily checkbox: ListTile with leading checkbox, zero padding
- Day buttons: Row with `MainAxisAlignment.spaceEvenly`, 40x40 circular containers
- 8dp spacing between checkbox and day grid

## Test Scenarios

### Widget Tests Required
1. **Initial state**: Verify initialSelectedDays displayed correctly
2. **Daily checkbox toggle ON**: Check daily, verify all 7 days selected, callback invoked
3. **Daily checkbox toggle OFF**: Uncheck daily, verify all days cleared, callback invoked
4. **Individual day select**: Tap Sunday, verify added to selection, callback invoked
5. **Individual day deselect**: Tap selected day, verify removed, daily checkbox unchecks
6. **Auto-daily check**: Manually select all 7 days, verify daily checkbox auto-checks
7. **Theme compliance**: Verify no hardcoded colors, uses Theme.of(context)

## Usage Example
```dart
DaySelector(
  initialSelectedDays: {1, 2, 3, 4, 5}, // Mon-Fri
  onDaysChanged: (selectedDays) {
    setState(() {
      this.selectedDays = selectedDays;
      isDailySelected = selectedDays.length == 7;
    });
  },
)
```

## Dependencies
- `flutter/material.dart`
- No state management dependencies
