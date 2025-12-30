# sleep-timer-core Specification

## Purpose
TBD - created by archiving change add-sleep-timer. Update Purpose after archive.
## Requirements
### Requirement: Sleep Timer Navigation
The system SHALL provide a sleep timer page accessible from the bottom navigation bar.

#### Scenario: Access sleep timer from bottom navigation
- **WHEN** user taps "Sleep Timer" in the bottom navigation bar
- **THEN** the system navigates to `/sleep-timer` route and displays the sleep timer page

#### Scenario: Sleep timer appears in navigation
- **WHEN** app loads
- **THEN** the system displays bottom navigation with tabs: Alarms, Missions, Sleep Timer, Modes, Settings

### Requirement: Sleep Timer Configuration
The system SHALL allow users to configure sleep timer duration and audio source using OptionCard widgets and modal pickers.

#### Scenario: Select WillUp white noise option
- **WHEN** user taps "Play WillUp White Noise" OptionCard
- **THEN** the system selects this option, displays radio button indicator as selected, and shows subtitle "Tap to select sound"

#### Scenario: Select external music option
- **WHEN** user taps "Use External Music" OptionCard
- **THEN** the system selects this option, displays radio button indicator as selected, and shows subtitle "Start music in Spotify/YouTube, then start timer"

#### Scenario: Open white noise sound picker
- **WHEN** user taps "Play WillUp White Noise" OptionCard while it is already selected
- **THEN** the system opens SoundPickerModal with type whiteNoise allowing user to select from app white noise sounds

#### Scenario: White noise sound selected
- **WHEN** user selects a sound from SoundPickerModal and saves
- **THEN** the system updates the OptionCard subtitle to show the selected sound name (e.g., "Ocean Waves")

#### Scenario: Open duration picker
- **WHEN** user taps rounded timer component
- **THEN** the system shows modal bottom sheet with CupertinoTimerPicker (hours/minutes mode) and current duration pre-selected

#### Scenario: Set custom duration
- **WHEN** user adjusts CupertinoTimerPicker and taps Save button in duration modal
- **THEN** the system closes modal and updates rounded timer component to display selected duration (e.g., "30:00")

### Requirement: Sleep Timer Execution
The system SHALL start a countdown timer and play selected audio when user taps the play button, using single-page state changes.

#### Scenario: Start timer with WillUp white noise
- **WHEN** user taps Play button (large icon below sleep animation) with white noise option selected and duration configured
- **THEN** the system changes page to active state, grays out music selection cards, starts countdown timer, begins playing selected white noise sound, animates circular progress on rounded timer component, and changes Play button to Stop button

#### Scenario: Start timer with external music
- **WHEN** user taps Play button with "Use External Music" option selected and duration configured
- **THEN** the system changes page to active state, grays out music selection cards, starts countdown timer (no WillUp audio playback), animates circular progress on rounded timer component, and changes Play button to Stop button

#### Scenario: Timer countdown display in rounded component
- **WHEN** sleep timer is active
- **THEN** the system displays remaining time inside rounded timer component in MM:SS format (or HH:MM:SS if over 1 hour) with tabular figures, updating every second

#### Scenario: Circular progress animation
- **WHEN** sleep timer is active
- **THEN** the system animates the outer stroke border of rounded timer component as a circular progress indicator showing percentage of time elapsed

#### Scenario: White noise playback during timer
- **WHEN** sleep timer is active with white noise option selected
- **THEN** the system plays selected white noise sound in a loop using WhiteNoisePlaybackController until timer completes or user stops early

#### Scenario: Lottie sleep icon animation
- **WHEN** sleep timer page is displayed (idle or active state)
- **THEN** the system displays animated Lottie icon loaded from local asset (assets/sleepTimer/nap.json) with continuous looping (repeat: true) centered below rounded timer component

### Requirement: Sleep Timer Control
The system SHALL allow users to stop the timer early using the stop button, maintaining single-page state management.

#### Scenario: Stop timer early
- **WHEN** sleep timer is active and user taps Stop button (large icon that replaced Play button)
- **THEN** the system stops countdown, stops white noise playback (if playing), changes page back to idle state (re-enables music cards, resets timer display to configured duration), and changes Stop button back to Play button

#### Scenario: Early stop does not affect external media
- **WHEN** user stops timer early while external music is playing
- **THEN** the system stops only WillUp white noise (if playing) and does NOT stop external media

#### Scenario: Duration picker disabled during active state
- **WHEN** sleep timer is active and user taps rounded timer component
- **THEN** the system does NOT open duration picker modal (interaction disabled during active state)

#### Scenario: Music selection disabled during active state
- **WHEN** sleep timer is active and user taps music selection OptionCards
- **THEN** the system does NOT change selection or open modals (cards are grayed out and disabled during active state)

### Requirement: Sleep Timer Completion
The system SHALL automatically stop all audio and show notification when sleep timer completes, returning page to idle state.

#### Scenario: Timer completes with WillUp white noise
- **WHEN** sleep timer reaches 00:00 with white noise playing
- **THEN** the system stops white noise playback, shows completion notification, changes page back to idle state (re-enables music cards, resets timer display), and changes Stop button back to Play button

#### Scenario: Timer completes with external media
- **WHEN** sleep timer reaches 00:00 while external media is playing
- **THEN** the system attempts to stop all external media playback using platform media controller API, shows completion notification, changes page back to idle state, and changes Stop button back to Play button

#### Scenario: Timer completes without audio
- **WHEN** sleep timer reaches 00:00 with no WillUp audio playing
- **THEN** the system shows completion notification, changes page back to idle state, and changes Stop button back to Play button

#### Scenario: Completion notification displayed
- **WHEN** sleep timer completes
- **THEN** the system shows notification with title "Sleep timer complete" and body "Your sleep timer has finished"

#### Scenario: Completion notification action
- **WHEN** user taps completion notification
- **THEN** the system opens app and navigates to sleep timer page

### Requirement: External Media Control
The system SHALL attempt to stop external media playback when sleep timer completes using platform-specific media controller APIs.

#### Scenario: Stop external media on Android
- **WHEN** sleep timer completes on Android device with active media sessions
- **THEN** the system uses MediaSessionManager to enumerate active sessions and sends stop command to each session

#### Scenario: Stop external media on iOS
- **WHEN** sleep timer completes on iOS device with active media playback
- **THEN** the system uses MPRemoteCommandCenter to send stop command

#### Scenario: External media control failure
- **WHEN** sleep timer completes and external media stop command fails
- **THEN** the system logs warning but continues with completion flow (shows notification)

#### Scenario: External media control unsupported
- **WHEN** sleep timer completes on platform where media control is unsupported
- **THEN** the system skips external media stop attempt and continues with completion flow

### Requirement: Sleep Timer State Management
The system SHALL manage sleep timer state using Riverpod provider following app architecture patterns.

#### Scenario: Timer state initialization
- **WHEN** app launches or navigates to sleep timer page
- **THEN** the system initializes sleep timer state with idle status, no active timer

#### Scenario: Timer state during execution
- **WHEN** sleep timer is active
- **THEN** the system maintains state with duration, start time, white noise settings, and calculates remaining time

#### Scenario: Timer state after completion
- **WHEN** sleep timer completes
- **THEN** the system resets state to idle status, clears active timer data

### Requirement: Sleep Timer Permissions
The system SHALL request notification listener permission on Android to enable external media control.

#### Scenario: Check notification listener permission - Android
- **WHEN** sleep timer feature initializes on Android
- **THEN** the system checks if notification listener permission is granted

#### Scenario: Request notification listener permission - Android
- **WHEN** user attempts to use sleep timer without notification listener permission on Android
- **THEN** the system shows permission explanation dialog and provides button to open notification listener settings

#### Scenario: Sleep timer without notification listener permission
- **WHEN** sleep timer completes without notification listener permission on Android
- **THEN** the system shows completion notification but does NOT attempt to stop external media (graceful degradation)

#### Scenario: iOS permissions not required
- **WHEN** sleep timer feature initializes on iOS
- **THEN** the system does NOT require any special permissions for media control (uses available APIs)

### Requirement: Sleep Timer UI Consistency
The system SHALL follow WillUp's dark theme and Material Design guidelines for sleep timer page, reusing existing widget patterns and applying AppColors throughout.

#### Scenario: Dark theme colors applied to page
- **WHEN** sleep timer page is displayed
- **THEN** the system applies scaffold background AppColors.surfaceA10, card backgrounds AppColors.surfaceA20, primary accent AppColors.primaryA10, and text colors from dark_theme.dart

#### Scenario: Theme colors applied to music selection cards
- **WHEN** sleep timer page renders OptionCard widgets for music selection
- **THEN** the system uses AppColors.surfaceA20 for card background, AppColors.primaryA10 for icons, AppColors.surfaceA60 for subtitle text, and radio button indicators colored AppColors.primaryA10 (selected) or AppColors.surfaceA40 (unselected)

#### Scenario: Theme colors applied to rounded timer component
- **WHEN** sleep timer page displays rounded timer component
- **THEN** the system uses Colors.white for timer text with tabular figures, AppColors.surfaceA40 for outer circle stroke (idle), AppColors.primaryA10 for animated progress stroke (active), and AppColors.surfaceA60 for placeholder text

#### Scenario: Theme colors applied to Play/Stop button
- **WHEN** sleep timer page displays Play/Stop button
- **THEN** the system uses AppColors.primaryA10 (teal) for Play icon and AppColors.danger (red) for Stop icon to indicate destructive action

#### Scenario: Theme colors applied to disabled state
- **WHEN** sleep timer is active and music selection cards are disabled
- **THEN** the system grays out text and icons using AppColors.surfaceA60 and reduces opacity to 0.5

#### Scenario: OptionCard widget reuse
- **WHEN** sleep timer page renders music selection options
- **THEN** the system uses OptionCard widget from `shared/widgets/option_card.dart` with icon, title, subtitle, and trailing radio button indicator

#### Scenario: Duration picker modal reuse
- **WHEN** user opens duration picker
- **THEN** the system uses modal bottom sheet pattern from `mode_setting_screen.dart` with CupertinoTimerPicker component

#### Scenario: Sound picker modal reuse
- **WHEN** user opens white noise sound picker
- **THEN** the system uses SoundPickerModal from `shared/widgets/sound_picker_modal.dart` with type whiteNoise

#### Scenario: Accessible countdown display
- **WHEN** sleep timer displays countdown in rounded timer component
- **THEN** the system uses tabular figures for monospace number display and large font size for readability

#### Scenario: Lottie animation integration
- **WHEN** sleep timer page renders sleep icon
- **THEN** the system uses lottie package to load and display animation from embed URL with smooth looping

