# Widget Contract: OptionCard

## Purpose
Reusable toggleable option card with icon, title, subtitle, and switch. Used by alarm settings (sound, vibration, snooze) and mode settings (app blocking, white noise).

## Widget API

### Constructor Props
```dart
OptionCard({
  Key? key,
  required IconData icon,
  required String title,
  required String subtitle,
  required bool value,
  required ValueChanged<bool> onChanged,
  VoidCallback? onTap,  // Optional: for additional settings
})
```

## Behavior Specifications

### Interaction
- **Switch toggle**: Tapping switch invokes `onChanged(newValue)`
- **Card tap**: If `onTap` provided, tapping card (excluding switch) invokes callback
- **Visual feedback**: Card shows ink splash on tap, switch shows Material ripple

### Layout
- **Card**: Material Card widget with default elevation
- **ListTile**: Leading icon, title/subtitle stack, trailing switch
- **Icon**: `Icon(icon)` using theme's icon color
- **Title**: `Text(title)` using theme's title text style
- **Subtitle**: `Text(subtitle)` using theme's subtitle text style
- **Switch**: `Switch(value, onChanged)` using theme's switch colors

### Theme Integration (Constitutional Requirement)
- **Card**: `Theme.of(context).cardTheme` (no custom colors)
- **Icon**: `Theme.of(context).iconTheme.color`
- **Title text**: `Theme.of(context).textTheme.titleMedium`
- **Subtitle text**: `Theme.of(context).textTheme.bodySmall`
- **Switch**: Uses `Theme.of(context).switchTheme` (platform-adaptive)
- **NO hardcoded colors, fonts, or sizes**

### States
- **Enabled (value=true)**: Switch in ON position, can toggle OFF
- **Disabled (value=false)**: Switch in OFF position, can toggle ON
- **Tappable**: If onTap provided, card is tappable for additional settings

## Test Scenarios

### Widget Tests Required
1. **Initial state**: Verify icon, title, subtitle, switch value displayed correctly
2. **Switch toggle**: Tap switch when OFF, verify onChanged invoked with true
3. **Card tap**: Tap card (not switch) when onTap provided, verify onTap invoked
4. **No card tap**: When onTap null, verify card tap doesn't trigger anything
5. **Theme compliance**: Verify no hardcoded styles, uses Theme.of(context)
6. **Accessibility**: Verify switch has semantic label from title

## Usage Example
```dart
OptionCard(
  icon: Icons.music_note,
  title: 'Alarm Sound',
  subtitle: 'Default ringtone',
  value: alarmSoundEnabled,
  onChanged: (value) {
    setState(() {
      alarmSoundEnabled = value;
    });
  },
  onTap: () {
    // Open sound picker dialog
    showSoundPickerDialog();
  },
)
```

## Dependencies
- `flutter/material.dart`
- No state management dependencies
