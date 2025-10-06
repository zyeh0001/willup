# Widget Contract: TimePicker

## Purpose
Reusable time selection widget with hour/minute wheel scrollers and AM/PM toggle. Used by alarm, pre-sleep mode, and study mode features.

## Widget API

### Constructor Props
```dart
TimePicker({
  Key? key,
  required int initialHour,        // 1-12
  required int initialMinute,      // 0-59
  required bool initialIsAM,       // true for AM, false for PM
  required ValueChanged<TimePickerValue> onTimeChanged,
})
```

### Callback Type
```dart
typedef TimePickerValue = ({
  int hour,      // 1-12
  int minute,    // 0-59
  bool isAM,     // true for AM, false for PM
});
```

## Behavior Specifications

### Time Selection
- **Hour wheel**: 1-12 with infinite scroll, selected item emphasized (larger font, primary color)
- **Minute wheel**: 0-59 with infinite scroll, selected item emphasized
- **AM/PM toggle**: Tappable buttons, selected state uses primary background color
- **Callback timing**: `onTimeChanged` invoked immediately when any value changes

### Theme Integration (Constitutional Requirement)
- **Selected text**: `Theme.of(context).colorScheme.primary` with fontSize 32, fontWeight bold
- **Unselected text**: `Theme.of(context).colorScheme.onSurface.withOpacity(0.4)` with fontSize 24
- **AM/PM selected**: `Theme.of(context).colorScheme.primary` background
- **AM/PM unselected**: `Theme.of(context).colorScheme.surface` background
- **NO hardcoded colors allowed**

### Accessibility
- Wheel scrollers use `FixedExtentScrollPhysics` for precise selection
- AM/PM buttons use semantic labels
- Sufficient touch target size (minimum 40x40)

## Test Scenarios

### Widget Tests Required
1. **Initial state**: Verify initial hour/minute/AM-PM displayed correctly
2. **Hour selection**: Scroll hour wheel, verify callback invoked with new hour
3. **Minute selection**: Scroll minute wheel, verify callback invoked with new minute
4. **AM/PM toggle**: Tap AM button when PM selected, verify callback invoked with isAM=true
5. **Theme compliance**: Verify no hardcoded colors, uses Theme.of(context) values
6. **Infinite scroll**: Verify wrapping behavior (12→1 for hours, 59→0 for minutes)

## Usage Example
```dart
TimePicker(
  initialHour: 7,
  initialMinute: 30,
  initialIsAM: true,
  onTimeChanged: (value) {
    setState(() {
      selectedHour = value.hour;
      selectedMinute = value.minute;
      isAM = value.isAM;
    });
  },
)
```

## Dependencies
- `flutter/material.dart`
- No state management dependencies (keep widget framework-agnostic)
