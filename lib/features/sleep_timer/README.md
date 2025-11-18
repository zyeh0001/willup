# Sleep Timer Feature

## Overview

The Sleep Timer feature allows users to set a countdown timer that plays calming sounds (WillUp white noise or external music apps) and automatically stops all audio when the timer completes.

## Architecture

This feature follows WillUp's feature-first modular architecture pattern and heavily reuses components from the Modes feature.

### Directory Structure

```
lib/features/sleep_timer/
├── presentation/           # UI screens and widgets
│   ├── sleep_timer_page.dart           # Main page (idle and active states)
│   └── widgets/
│       └── rounded_timer_display.dart  # Custom circular timer widget
├── domain/                # Business logic
│   ├── sleep_timer.dart                # Data model
│   └── sleep_timer_controller.dart     # State management controller
├── providers/             # Riverpod providers
│   └── sleep_timer_provider.dart
└── services/              # Platform integrations
    └── media_controller_service.dart   # External media control
```

## Code Reuse Strategy

### From Modes Feature
- **Duration Picker Modal Pattern:** Reuses `CupertinoTimerPicker` modal from `mode_setting_screen.dart`
- **White Noise Playback:** Delegates to existing `WhiteNoisePlaybackController`
- **Session State Management:** Follows `ModeSessionController` pattern (idle ⟷ active)

### From Shared Widgets
- **OptionCard:** For music selection radio buttons
- **SoundPickerModal:** For white noise sound selection

## Key Features

1. **Single-Page Design:** Idle and active states on the same page (no navigation)
2. **Music Selection:** OptionCard radio buttons (WillUp white noise OR external music)
3. **Duration Configuration:** Tap rounded timer → modal with CupertinoTimerPicker
4. **Visual Design:** Rounded timer component + Lottie animation + Play/Stop button
5. **Auto-Stop Behavior:** Stops WillUp white noise + attempts to stop external media (Spotify/YouTube/etc.)
6. **Completion Notification:** Shows notification when timer completes

## Theme Colors

All UI components use WillUp's dark theme colors from `app/theme/dark_theme.dart`:
- Scaffold: `AppColors.surfaceA10` (#121212)
- Cards: `AppColors.surfaceA20` (#282828)
- Primary accent: `AppColors.primaryA10` (#77DAC8 - teal)
- Danger: `AppColors.danger` (#9C2121 - red for Stop button)

## Dependencies

- `lottie: ^3.1.0` - For sleep animation (nap.json)
- Existing packages: just_audio, audio_session, flutter_local_notifications, flutter_riverpod

## Implementation Status

See `openspec/changes/add-sleep-timer/tasks.md` for detailed task breakdown and progress.
