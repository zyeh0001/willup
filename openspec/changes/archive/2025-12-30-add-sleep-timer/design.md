# Design: Sleep Timer Feature

**Change ID:** `add-sleep-timer`

## Architecture Overview

The sleep timer feature follows WillUp's feature-first modular architecture pattern. It sits alongside Alarms, Missions, and Modes as a peer top-level feature.

**Code Reuse Strategy:** Sleep timer heavily reuses components from the Modes feature since both share similar patterns (duration setup, white noise playback during session). See "Reusable Components" section below.

```
lib/features/sleep_timer/
├── presentation/           # UI screens and widgets
│   ├── sleep_timer_page.dart           # Main page with timer setup
│   └── widgets/
│       └── rounded_timer_display.dart  # Custom circular timer widget
├── domain/                # Business logic
│   ├── sleep_timer.dart
│   └── sleep_timer_controller.dart
├── providers/             # State management
│   └── sleep_timer_provider.dart
└── services/              # Platform integrations
    └── media_controller_service.dart

# Reused from existing features:
# - shared/widgets/option_card.dart (for music selection)
# - modes duration picker modal pattern (CupertinoTimerPicker)
# - modes WhiteNoisePlaybackController (for audio playback)
# - shared/widgets/sound_picker_modal.dart (for sound selection)
```

## Reusable Components

Sleep timer leverages existing code from Modes and shared widgets to minimize implementation effort:

### From Modes Feature

1. **Duration Picker Pattern** (`mode_setting_screen.dart:129-182`)
   - Modal bottom sheet with `CupertinoTimerPicker` (hours/minutes)
   - Same interaction pattern: tap timer → modal appears → select duration → save
   - Reuse the exact modal pattern, just adapt the trigger UI

2. **White Noise Playback** (`WhiteNoisePlaybackController`)
   - Already handles audio session management, play/pause, background behavior
   - Supports loading sounds from `AlarmSound` model
   - Sleep timer controller will delegate to this existing controller

3. **Mode Session Pattern**
   - Timer state management (start time, duration, remaining calculation)
   - Session lifecycle (start → active → complete)
   - Notification handling on completion

### From Shared Widgets

1. **OptionCard** (`shared/widgets/option_card.dart`)
   - Used for music/white noise selection radio buttons
   - Consistent with alarm and mode settings UI
   - Supports icon, title, subtitle, trailing widget

2. **SoundPickerModal** (`shared/widgets/sound_picker_modal.dart`)
   - Already supports `SoundPickerType.whiteNoise`
   - Same modal used in alarm sound selection
   - Returns `AlarmSound` model

### New Components Needed

1. **RoundedTimerDisplay** - Custom circular timer widget with Lottie animation
2. **MediaControllerService** - Platform channel for external media control
3. **SleepTimerController** - Riverpod controller (similar to ModeSessionController)

## Component Design

### 1. Data Model

```dart
class SleepTimer {
  final String id;
  final Duration duration;
  final DateTime? startedAt;
  final bool playWhiteNoise;
  final AlarmSound? whiteNoiseSound;
  final double whiteNoiseVolume;

  bool get isActive => startedAt != null;
  Duration get remaining { /* calculate */ }
  Duration get elapsed { /* calculate */ }
  bool get isComplete => remaining <= Duration.zero;
}
```

**Design Rationale:** Simple data model without session persistence for MVP. This keeps the feature lightweight and easy to use. If users request persistence across app restarts, we can add it in a future iteration.

### 2. Sleep Timer Controller

**Responsibilities:**
- Start/stop timer
- Track timer state (duration, remaining time)
- Control WillUp white noise playback
- Trigger media controller service at completion
- Show completion notification

**State Machine:**
```
IDLE -> ACTIVE -> COMPLETED -> IDLE
  |       |
  +-------+ (can stop early)
```

**Design Rationale:** Use Riverpod Notifier pattern consistent with `ModeSessionController`. This provides reactive state updates for UI and clean separation of concerns.

### 3. Media Controller Service

**Platform Abstraction:**

```dart
abstract class MediaControllerService {
  /// Attempts to stop all external media playback
  /// Returns true if successful, false if failed or unsupported
  Future<bool> stopAllMedia();

  /// Checks if media control is available on this platform
  bool get isSupported;
}
```

**Android Implementation:**
- Use `MediaController` API to enumerate active media sessions
- Send pause/stop commands to all sessions
- Fallback: simulate media button press (KEYCODE_MEDIA_STOP)

**iOS Implementation:**
- Use `MPRemoteCommandCenter` to send stop command
- Alternatively: Audio session interruption

**Design Rationale:** Abstract platform differences behind service interface. Best-effort approach since external app control is inherently unreliable. Document limitations clearly in UI.

### 4. Navigation Integration

**Bottom Navigation Update:**
```
[Alarms] [Missions] [Sleep Timer] [Modes] [Settings]
```

**Route:**
```dart
GoRoute(
  path: '/sleep-timer',
  builder: (context, state) => const SleepTimerPage(),
  routes: [
    GoRoute(
      path: 'active',
      builder: (context, state) => const SleepTimerActiveScreen(),
    ),
  ],
)
```

**Design Rationale:** Sleep timer is important enough to deserve bottom nav placement. Placing it between Missions and Modes creates logical flow: wake up (Alarms/Missions) -> sleep (Sleep Timer) -> focus (Modes).

### 5. User Flows

#### Starting a Sleep Timer

```
User lands on Sleep Timer Page (from bottom nav)
  └─> Taps music selection OptionCard (radio style)
      ├─> Option 1: "Play WillUp White Noise"
      │   └─> If selected, taps card again to open SoundPickerModal
      │       └─> Selects white noise sound → subtitle updates with sound name
      └─> Option 2: "Use External Music" (just selects, no modal)
  └─> Taps rounded timer component
      └─> Duration picker modal appears (CupertinoTimerPicker)
          └─> Selects hours/minutes → taps Save
              └─> Timer display updates (e.g., "30:00")
  └─> Taps Play button (large icon below sleep animation)
      └─> Page state changes to Active:
          ├─> Music cards grayed out
          ├─> Timer starts counting down
          ├─> Circular progress animates
          ├─> If white noise selected: starts playing
          └─> Play button changes to Stop button
```

#### Timer Completion

```
Timer reaches 00:00
  ├─> Stop WillUp white noise (if playing)
  ├─> Call MediaControllerService.stopAllMedia()
  ├─> Show notification "Sleep timer complete"
  └─> Return to Sleep Timer Page (idle state)
```

#### Early Stop

```
User taps Stop button (while timer active)
  ├─> Stop WillUp white noise (if playing)
  ├─> Do NOT stop external media
  ├─> Page state changes back to Idle:
  │   ├─> Music cards enabled again
  │   ├─> Timer display resets to configured duration
  │   └─> Stop button changes back to Play button
  └─> Timer paused/reset (ready for restart)
```

### 6. UI/UX Design

**Sleep Timer Page (Idle State):**

**Theme Colors Applied:**
- Scaffold background: `AppColors.surfaceA10` (#121212)
- Cards: `AppColors.surfaceA20` (#282828)
- Primary accent: `AppColors.primaryA10` (#77DAC8 - teal)
- Text primary: `Colors.white`
- Text secondary: `AppColors.surfaceA60` (#8B8B8B)
- Icons: `AppColors.primaryA10`

Layout (top to bottom):
1. **Music Selection** - Two `OptionCard` widgets in radio button style:
   - **Option 1: "Play WillUp White Noise"**
     - Icon: `Icons.music_note` (color: `AppColors.primaryA10`)
     - Subtitle: Shows selected sound name or "Tap to select sound" (color: `AppColors.surfaceA60`)
     - Trailing: Radio button indicator (selected: `AppColors.primaryA10`, unselected: `AppColors.surfaceA40`)
     - Background: `AppColors.surfaceA20` (Card theme)
     - onTap: If selected, opens `SoundPickerModal` (type: whiteNoise)
   - **Option 2: "Use External Music"**
     - Icon: `Icons.library_music` (color: `AppColors.primaryA10`)
     - Subtitle: "Start music in Spotify/YouTube, then start timer" (color: `AppColors.surfaceA60`)
     - Trailing: Radio button indicator (selected: `AppColors.primaryA10`, unselected: `AppColors.surfaceA40`)
     - Background: `AppColors.surfaceA20` (Card theme)

2. **Rounded Timer Component** - Custom circular widget:
   - Outer circle stroke: `AppColors.surfaceA40` (idle), animates with `AppColors.primaryA10` (active)
   - Inner timer text: `Colors.white` with tabular figures, large font size
   - Placeholder text "--:--": `AppColors.surfaceA60` (when not set)
   - Background: Transparent or `AppColors.surfaceA20.withOpacity(0.3)`
   - onTap: Opens duration picker modal (same pattern as Modes)

3. **Sleep Icon** - Lottie animation:
   - Local asset: `assets/sleepTimer/nap.json`
   - Widget: `Lottie.asset('assets/sleepTimer/nap.json', repeat: true)`
   - Centered below timer, moderate size (e.g., 150x150)
   - No explicit color tinting (respects animation's native colors)

4. **Start/Stop Button** - Icon button below sleep animation:
   - **Idle state:**
     - Icon: `Icons.play_circle_filled` (size: 80-100)
     - Color: `AppColors.primaryA10` (teal accent)
   - **Active state:**
     - Icon: `Icons.stop_circle` (size: 80-100)
     - Color: `AppColors.danger` (#9C2121 - red) to indicate destructive action
   - onTap:
     - Idle → Active: Starts timer with selected config
     - Active → Idle: Stops timer early (does NOT stop external media)

**Sleep Timer Page (Active State):**

Same page, but state changes with theme colors:
1. **Music selection cards:** Disabled appearance
   - Background: `AppColors.surfaceA20` (unchanged)
   - Text/icons: `AppColors.surfaceA60` (grayed out)
   - Opacity: 0.5 or use disabled color scheme
   - onTap: Disabled (no interaction)

2. **Rounded timer component:**
   - Inner text: Live countdown (e.g., "23:45") in `Colors.white`
   - Outer circle: Animated circular progress
     - Progress stroke: `AppColors.primaryA10` (teal)
     - Background stroke: `AppColors.surfaceA40`
     - Stroke width: 8-10
     - Sweeps from 0° to 360° as timer counts down
   - onTap: Disabled during active state

3. **Sleep icon:** Continues animating (no color change)

4. **Play button → Stop button:**
   - Icon changes from Play to Stop
   - Color changes from `AppColors.primaryA10` (teal) to `AppColors.danger` (red)

**Duration Picker Modal:**
- Modal bottom sheet (same as `mode_setting_screen.dart:129-182`)
- Background: `AppColors.surfaceA20` (sheet surface)
- Title: "Sleep Timer Duration" (color: `Colors.white`)
- Body: `CupertinoTimerPicker` (mode: `hm` - hours and minutes)
  - Text color: `Colors.white`
  - Highlight color: `AppColors.primaryA10.withOpacity(0.3)`
- Save button: Uses theme's `FilledButton` style
  - Background: `AppColors.primaryA20`
  - Text: `Colors.black` (onPrimary)

**Completion Notification:**
- Title: "Sleep timer complete"
- Body: "Your sleep timer has finished"
- Action: Tap to open app

**Design Rationale:**
- Reuse proven patterns from Modes (duration picker) and Alarms (sound picker, OptionCard)
- Single-page experience (no separate active screen) - timer runs on same page
- Visual feedback: Lottie animation + animated circular progress
- Simple state machine: Idle ⟷ Active (toggle via play/stop button)

## Data Flow

```
User Interaction
    ↓
SleepTimerPage (UI)
    ↓
SleepTimerController (State Management)
    ↓
WhiteNoisePlaybackController (if WillUp audio selected)
MediaControllerService (on completion)
NotificationService (on completion)
```

## Platform Channel Design

### Android (Kotlin)

```kotlin
class MediaControllerChannel(private val context: Context) {
    fun stopAllMedia(): Boolean {
        val mediaSessionManager = context.getSystemService(
            Context.MEDIA_SESSION_SERVICE
        ) as MediaSessionManager

        val controllers = mediaSessionManager.getActiveSessions(
            ComponentName(context, NotificationListener::class.java)
        )

        var success = false
        for (controller in controllers) {
            controller.transportControls.stop()
            success = true
        }

        return success
    }
}
```

**Required Permissions:**
- `android.permission.BIND_NOTIFICATION_LISTENER_SERVICE`

### iOS (Swift)

```swift
class MediaControllerChannel {
    func stopAllMedia() -> Bool {
        let commandCenter = MPRemoteCommandCenter.shared()
        commandCenter.stopCommand.isEnabled = true

        // Trigger stop command
        let event = MPRemoteCommandEvent()
        return commandCenter.stopCommand.perform(event: event)
    }
}
```

**Design Rationale:** iOS media control is more limited than Android. We'll do our best with available APIs and clearly communicate limitations to users.

## Error Handling

| Scenario | Handling |
|----------|----------|
| External media stop fails | Log warning, show notification anyway (silent failure) |
| White noise fails to play | Show error message, allow timer to continue |
| Timer state lost on app kill | Accept limitation for MVP; timer just stops |
| Notification permission denied | Timer still completes, just no notification |

**Design Rationale:** Graceful degradation. Core timer functionality should work even if auxiliary features fail.

## Testing Strategy

### Unit Tests
- Sleep timer model calculations (remaining, elapsed, isComplete)
- Sleep timer controller state transitions
- Duration picker validation

### Integration Tests
- Start timer with WillUp white noise
- Start timer without audio
- Early stop
- Completion flow
- Notification delivery

### Manual Testing
- Test with Spotify playing in background
- Test with YouTube playing in background
- Test with Netflix playing in background
- Test on both Android and iOS

## Performance Considerations

- Timer tick rate: 1 second (using `Timer.periodic`)
- No background processing needed for MVP
- Foreground service on Android if we add persistence later

## Security & Privacy

- No data collection
- No external network calls
- Media control requires notification listener permission (Android) - clearly explained in UI

## Accessibility

- All interactive elements have semantic labels
- Countdown display uses tabular figures for readability
- High contrast for timer display
- Support for screen readers

## Dependencies

### New Package Required

Add to `pubspec.yaml`:
```yaml
dependencies:
  lottie: ^3.1.0  # For sleep icon animation

flutter:
  assets:
    - assets/sleepTimer/  # Directory containing nap.json
```

**Note:** The `assets/sleepTimer/nap.json` file already exists in the project.

### Existing Packages Used

- `just_audio` - White noise playback (already in project)
- `audio_session` - Background audio management (already in project)
- `flutter_local_notifications` - Completion notification (already in project)
- `flutter_riverpod` - State management (already in project)

## Future Enhancements (Out of Scope)

1. **Session Persistence:** Save timer state, survive app termination
2. **Gradual Volume Fade:** Fade out audio over last 5 minutes
3. **Repeat/Loop:** Option to repeat timer automatically
4. **Wake Alarm Integration:** Set alarm to go off X hours after sleep timer completes
5. **Sleep Tracking:** Log sleep sessions (requires significant new architecture)
6. **Smart Duration:** Suggest timer duration based on time of day
7. **Download Lottie Animation:** Currently using embed URL; could download and bundle for offline use
