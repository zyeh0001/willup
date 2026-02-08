
# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**WillUp** is a mission-based alarm clock app designed to train willpower and help users own their morning. The app has two core features:
1. **Mission Alarms**: Alarms that require completing real-world tasks (mirror selfie, shake phone, draw perfect shape) before dismissal
2. **Modes**: Sleep, Focus, and custom modes with app blocking, white noise, and do-not-disturb capabilities

- **Tagline:** Train your will. Own your morning.
- **Framework:** Flutter 3.35.5 (stable channel)
- **Dart SDK:** ^3.9.2
- **Primary Platforms:** iOS and Android
- **State Management:** Riverpod 3.0 (implemented)
- **Navigation:** go_router (implemented)
- **Current Status:** Active development - Phase 1 mission system COMPLETE (mirror photo mission fully integrated)

## Recent Changes

- **Alarm & Mission Improvements (2026-02-08)**:
  - **Early Wake from Snooze**: Users can tap a snoozed alarm card to start missions early; back button appears to return if they change their mind
  - **Unsaved Changes Guard**: Bottom navigation now prompts before switching tabs when create/edit screens have unsaved changes
  - **Alarm Config Persistence**: All mission types (selfie, shake, shape) now save alarm config for timeout resume; previously only selfie did this
  - **AlarmConfigSaver Service**: Centralized service for saving/clearing alarm config with `saveFromProvider()` helper
  - **Duration Formatter Fixes**:
    - Now shows hours AND minutes (e.g., "2 hours 30 minutes" instead of just "2 hours")
    - Shows "Wed 6:00 PM" format for alarms >24 hours away
    - Fixed one-time alarm date: if time passed today, correctly uses tomorrow
  - **Pulsing Status Badge**: New animated badge widget for in-progress alarm cards
  - **Alarm Card UI Refresh**: Improved layout with badge positioning, better disabled states
  - **Mission Success Cleanup**: Now clears saved alarm config after mission completion

- **Modes Improvements (2026-02-08)**:
  - **Mode Session Reschedule**: Recurring modes now properly reschedule after session completes
  - **Permission Flow Change**: App blocker permissions checked when starting mode (not when toggling in settings)
  - **External Music Permissions**: Modes with external music now request only `notificationListener` permission
  - **Navigation Consistency**: Fixed go_router navigation in mode settings and schedule screens

- **Code Quality & Testing (2026-01-07)**:
  - Fixed 10 `use_build_context_synchronously` lint warnings across alarm and mode screens
  - Optimized const keyword placement for better widget tree performance
  - Fixed navigation flag cleanup preventing potential deadlocks in alarm screen
  - Optimized CustomPainter `shouldRepaint` in shape drawing canvas for 60+ FPS performance
  - Added comprehensive test suite: 45 tests (43 passing, 95.6% success rate)
  - Test coverage: alarm models, snooze logic, mission requirements, alarm ringing UI

- **Modes UI Refresh (2025-12-19)**: Simplified modes list page with tap-to-start cards, three-dot menus for Edit/Delete, removed Quick Start section, removed schedule toggles, enhanced confirmation modal, and renamed "Pre-sleep" to "Sleep" mode.
- Added a dedicated `WhiteNoisePlaybackController` (Riverpod + `just_audio`) to manage Mode session white noise with auto-start, manual Play/Pause, session-only overrides, and background-safe playback via `AudioSession`.
- Mode Session UI now includes an inline White Noise control card with Play/Pause controls and a tap-through bottom sheet for swapping sounds without leaving the session.

## Essential Commands

### Development

```bash
# Install dependencies
flutter pub get

# Run the app (on connected device/emulator)
flutter run

# Run with hot reload enabled (automatically on by default)
flutter run

# Run on specific device
flutter run -d <device-id>

# List available devices
flutter devices
```

### Testing

```bash
# Run all tests
flutter test

# Run a specific test file
flutter test test/widget_test.dart

# Run tests with coverage
flutter test --coverage
```

### Code Quality

```bash
# Run static analysis
flutter analyze

# Format code
dart format .

# Fix auto-fixable linting issues
dart fix --apply
```

### Building

```bash
# Build for Android
flutter build apk        # Debug APK
flutter build appbundle  # Release bundle for Play Store

# Build for Web
flutter build web

# Build for iOS (requires Xcode)
flutter build ios

# Clean build artifacts
flutter clean
```

## Project Structure

### Target Architecture (Feature-First)

```
lib/
├── features/
│   ├── alarm/
│   │   ├── presentation/        # Alarms list, edit/create alarm, alarm ringing screen
│   │   ├── models/              # Alarm model (time, name, days, missions, sound, vibration, snooze, extra load)
│   │   ├── providers/           # Alarm state management
│   │   └── services/            # Alarm scheduling and triggering
│   ├── missions/
│   │   ├── presentation/        # Mission selection, mission detail modal, mission execution screens
│   │   ├── models/              # Mission models (shake, selfie, shape)
│   │   ├── providers/           # Mission state and progress tracking
│   │   └── services/            # Mission validation (AI stub for selfie, shake counter, shape matching)
│   ├── modes/
│   │   ├── presentation/        # Modes list, create/edit mode, in-mode screen
│   │   ├── models/              # Mode model (name, schedule/timer, apps, white noise, DND, strict mode)
│   │   ├── providers/           # Mode state management
│   │   └── services/            # App blocking, white noise playback, DND control
│   └── settings/                # User preferences and configuration
├── shared/                      # Shared widgets and utilities
├── core/
│   ├── services/                # Business logic services (AI validation, notifications, permissions)
│   ├── models/                  # Shared data models
│   └── utils/                   # Helper functions and constants
└── app/
    ├── theme/                   # App theming (dark theme only for MVP)
    └── router.dart              # go_router configuration (alarm/modes tabs)

test/
├── features/
│   ├── alarm/
│   │   ├── integration/         # Integration tests for alarm flows
│   │   │   └── alarm_ringing_flow_test.dart  # 7 tests (5 passing)
│   │   └── models/              # Unit tests for alarm models
│   │       ├── alarm_model_test.dart         # 24 tests (all passing)
│   │       └── snooze_config_test.dart       # 14 tests (all passing)
│   ├── modes/
│   │   ├── integration/         # Integration tests for modes
│   │   ├── domain/              # Domain logic tests
│   │   └── presentation/        # UI component tests
└── widget_test.dart             # Basic widget tests

Platform-specific:
android/                         # Android native code (alarm permissions, accessibility service for app blocking)
ios/                             # iOS native code (notification handling, screen time API for app blocking)
web/                             # Web platform code
linux/                           # Linux platform-specific code
macos/                           # macOS platform-specific code
windows/                         # Windows platform-specific code
```

### Current Structure

**Fully Implemented** - Feature-first architecture with comprehensive test coverage:
- Alarm feature: models, providers, services, UI screens (✓ Complete)
- Missions feature: selfie, shake, shape missions (✓ Complete)
- Modes feature: sleep/focus modes, app blocking, white noise (✓ Complete)
- Test suite: 45 tests across alarm feature (95.6% passing)

**Code Quality Metrics**:
- Static analysis: 0 lint warnings
- All files formatted with `dart format`
- No BuildContext async gaps
- Optimized CustomPainter for smooth 60+ FPS drawing
- Race condition protections in place

## Code Architecture

### Core Concepts

WillUp has **two main features** with distinct user flows:

#### 1. Mission-Based Alarm Flow
`Alarm rings → User clicks "Start Mission" → Alarm pauses → 30-second inactivity timer starts → User completes mission → Mission validated → Alarm dismissed`

**Timeout behavior**: If no mission activity detected within 30 seconds, alarm resumes ringing and user returns to alarm ringing screen. User must click "Start Mission" again to retry.

#### 2. Modes System Flow
**Scheduled Mode**: `Time matches schedule → Notification fires → User clicks notification → In-mode screen shown → Mode runs with app blocking/white noise/DND → Timer ends → Mode exits`

**Tap-to-Start Mode**: `User taps mode icon → Confirmation modal shows duration, end time, and warnings → User taps "Start" → In-mode screen shown immediately → Mode runs → Timer ends or user stops → Mode exits`

**Note**: Any mode can be started by tapping its card icon, regardless of whether it has a schedule configured.

### Key Components (Planned)

#### Theming
- **Dark theme only** for MVP - all UI must use theme values from `app/theme/` (no hardcoded colors/fonts/spacing)

#### Alarm Feature
**Pages**:
- **Alarms List (Home)**: Default home page, shows alarm cards with:
  - Preview text: alarm time, alarm name, scheduled days
  - Day indicator: Single day shows full name (e.g., "SUN"), multiple days show first letter with dots above selected days (M•T•W pattern with • above M, T, W)
  - Toggle switch to enable/disable alarm
  - Add button (bottom-right corner) navigates to Create Alarm
  - Tapping card navigates to Edit Alarm
- **Edit/Create Alarm**: Configure:
  1. Alarm time with AM/PM selector
  2. Days of week
  3. Alarm name
  4. Wake-up missions (max 3) - clicking navigates to Mission Selection page
  5. Alarm sound: default OS system ringtones, app-provided options, or user's local music
  6. Vibration toggle
  7. Snooze option toggle
  8. Extra load toggle: gradually increases alarm volume from low to maximum
- **Mission Selection**: Separate page showing list of available missions:
  - 3 mission types: Take a selfie in front of mirror, Draw perfect shape, Shake phone
  - Tapping mission card opens bottom sheet modal showing:
    - Example section at top
    - Configuration section for mission-specific settings
    - "Try Now" button to test the mission
    - "Save" button to select the mission
- **Alarm Ringing Screen**: Full-screen UI with wake lock
  - "Snooze" button (if snooze enabled in config)
  - "Start Mission" button
  - Back button disabled, screen non-dismissable
- **Mission Execution Screens**: Real-time progress display for:
  - Shake mission: shake counter progress
  - Selfie mission: camera preview with validation feedback
  - Shape mission: blank canvas with target shape indicator and accuracy score display

**Models**:
- Alarm: time, name, days[], missions[] (max 3), sound, vibration, snooze, extraLoad

**Services**:
- AlarmSchedulingEngine: Uses `flutter_local_notifications` for background/killed app support
- MissionTimer: 30-second inactivity detection during mission pause

#### Mission Engine
**Three mission types for MVP**:
1. **Mirror Selfie Mission**: Front-facing camera capture, AI validation (stubbed with random success)
2. **Perfect Shape Mission**: Draw a shape (circle, triangle, or square) in one continuous stroke on a blank canvas
   - **Configuration**: User selects eligible shapes (any combination of circle, triangle, square, or "random") and required passing score (60%, 70%, 80%, or 90%)
   - **Validation**: App normalizes stroke (position, scale, rotation) and computes matching accuracy using geometric point-distance matching
   - **Pass/Fail**: Score must meet or exceed user-selected threshold; otherwise retry
   - **Performance**: Fully offline processing with near-instant (<100ms) feedback, no image/data storage
3. **Shake Mission**: Accelerometer-based shake detection (configurable target, default 50)

**Note**: Water Photo mission and Repeat Sentence mission removed from MVP scope per updated requirements

**Validation Services**:
- AIValidationService: Stubbed image validation with `Future.delayed` and random success (for selfie mission)
- ShapeValidator: Geometric normalization + point-distance matching against ideal shapes (for shape mission)

**Phase 1 Implementation (COMPLETE)**:
- **Implemented**: Mirror Photo Mission with camera capture, idle timer, mission execution flow
- **Location**: `lib/features/missions/` (models, services, screens, widgets, providers)
- **Key Files**:
  - Models: `mission.dart`, `photo_mission.dart`, `mission_configuration.dart`, `mission_progress.dart`, `mission_enums.dart`
  - Services: `camera_service.dart`, `idle_timer_service.dart`, `mission_validator.dart`
  - Screens: `mission_selection_page.dart`, `mission_execution_page.dart`, `photo_mission_execution_screen.dart`, `mission_success_page.dart`
  - Widgets: `mission_card.dart`, `mission_details_sheet.dart`
  - Providers: `mission_definitions_provider.dart`, `mission_state_provider.dart`, `mission_execution_provider.dart`
- **Alarm Integration**: Alarm model extended with `missionConfig` field, ringing screen shows "Start Mission" button
- **Navigation**: 3 new routes (`/missions`, `/missions/execute`, `/missions/success`) integrated with go_router
- **Validation**: Photo validation always succeeds (stubbed for Phase 1 per FR-039)
- **Persistence**: 30-second idle timer state persists across app force-close using shared_preferences
- **Next Phase**: Shape and Shake missions (Phase 2)

#### Modes Feature
**Pages**:
- **Modes List**: Shows mode cards with preview information:
  - Mode icon, name, and duration with features (e.g., "90 min • White noise", "90 min • External music)
  - Schedule days (MTWTFSS) and time (only shown when schedule is enabled)
  - Three-dot menu icon for accessing Reset options for default mode, Delete option for custom mode.
  - Active badge when mode session is running
  - Add button navigates to Create Mode
  - **Tapping mode card** shows confirmation modal then starts the mode
  - **Three-dot menu behavior**:
    - Default modes (Sleep, Focus): Shows only "Reset" option
    - Custom modes: Shows "Delete" and "Delete" options
- **Mode Start Confirmation Modal**: Shown when user taps a mode card:
  - Title: "Start <Mode Name>" (e.g., "Start Sleep Mode")
  - Duration and end time on one line: "45 min • Ends at 10:30 PM"
  - Strict mode warning (if applicable): Icon + red text "Strict mode — cannot be paused or stopped"
  - "Start" button (primary) and "Cancel" button (secondary)
  - Compact, calm design with reduced spacing
  - Prevents starting if An active session is already running. active (shows snackbar: "An active session is already running. active")
- **Create/Edit Mode**: User can edit a default mode, and create/edit a custom mode:
  1. Name - prefilled based on type selection:
     - "Sleep" for Sleep mode (read-only for default mode)
     - "Focus" for Focus mode (read-only for default mode)
     - User-defined for Custom mode
  2. Schedule: time + days of week OR timer-only (duration without schedule) - mutually exclusive options
     - Scheduled: mode starts at specific time on selected days (requires user to click notification)
     - Timer-only: mode requires manual activation via quick start, runs for specified duration
  3. App blocking: select apps to block during mode (requires accessibility permission)
  4. Audio: select white noise/ external music sources and volume level
  5. Do Not Disturb: toggle to silence notifications during mode
  6. Strict mode: toggle to disable pause/stop buttons (mode cannot be exited early, persists through app termination)
- **In-Mode Screen**: Full-screen UI showing:
  - Current time OR countdown timer (depending on mode type)
  - White noise animation at corner of screen
  - Pause button (hidden if strict mode enabled)
  - Stop button (hidden if strict mode enabled)
  - Mute button for white noise (always visible)
  - Appears full-screen automatically when user tries to open a blocked app
  - In strict mode: persists even if user terminates app in background, only timer completion exits mode

**Mode Activation Flows**:
- **Scheduled Mode Flow**: Time matches schedule → notification fires → user clicks notification → in-mode screen appears
- **Manual Start Flow**: User taps mode card → confirmation modal appears → user confirms → in-mode screen appears immediately
- **Active Session Conflict**: If session already active, tapping another mode card shows snackbar "An active session is already running. active" (does not show confirmation modal)
- **Using Phone During Mode**: User can still use phone, but blocked apps trigger in-mode screen overlay to prevent access

**Models**:
- Mode: name, schedule (time, days[]) OR timerDuration, blockedApps[], whiteNoise, doNotDisturb, strictMode

**Services**:
- AppBlockingService: Overlay system for blocking apps (Android Accessibility Service / iOS Screen Time API)
  - Detects when user tries to open blocked app
  - Triggers in-mode screen to appear full-screen
  - In strict mode: ensures blocking persists even after app termination
- WhiteNoisePlayer: Uses `just_audio` for looping audio playback with volume control
- NotificationService: Fires scheduled mode notifications at configured time + days
- ModeTimerService: Manages countdown/duration tracking, handles mode completion

### State Management Pattern

- **Riverpod** for global state (alarm status, mission progress, user settings)
- **Feature-based providers** for each module
- **Immutable models** using `freezed` for data classes

### Development Patterns

- Feature-first modular architecture for testability and scalability
- Mission-based control flow for alarm dismissal
- Stubbed AI services for MVP (designed for future API integration)
- Material Design with minimal bright theme (white/yellow/blue)
- Linting enforced via `flutter_lints` package (analysis_options.yaml)

## Testing Strategy

### Current Test Coverage (45 tests, 95.6% passing)

#### Alarm Feature Tests ✅
**Unit Tests (38 tests, 100% passing)**:
- `alarm_model_test.dart` (24 tests):
  - Alarm creation and validation
  - Mission requirements (max 3 missions)
  - Snooze configuration
  - Recurrence rules (weekly, daily, specific days)
  - TimeLocal formatting
  - copyWith immutability
  - Sound, vibration, volume ramp settings
- `snooze_config_test.dart` (14 tests):
  - Snooze intervals and max counts
  - Remaining snooze calculations
  - Disabled snooze handling
  - Edge cases (zero max, large intervals)

**Integration Tests (7 tests, 71% passing)**:
- `alarm_ringing_flow_test.dart`:
  - ✅ Screen rendering (time, quotes, weather)
  - ✅ Dismiss button when no missions
  - ✅ Snooze button visibility
  - ✅ Back navigation prevention (PopScope)
  - ⚠️ Mission button display (needs alarm resolver mock)
  - ⚠️ Snooze with active alarm (needs alarm resolver mock)

#### Modes Feature Tests ✅
**Integration & Unit Tests** (existing):
- Mode session white noise playback
- External music stop on timer completion
- White noise control card UI
- Domain logic for mode scheduling

#### Pending Test Areas
- Mission execution flows (shake, selfie, shape validation)
- Alarm scheduling and triggering
- Mode app blocking detection
- Full end-to-end alarm lifecycle

### Running Tests
```bash
# Run all tests
flutter test

# Run alarm tests only
flutter test test/features/alarm/

# Run with coverage
flutter test --coverage
```

## Key Dependencies

### Core Packages (Planned)
- `riverpod` / `hooks_riverpod` - State management
- `go_router` - Navigation and routing
- `flutter_local_notifications` - Alarm scheduling
- `shared_preferences` - User settings persistence

### Mission-Specific Packages
- `shake` - Shake detection for shake mission
- `camera` / `image_picker` - Camera access for mirror selfie mission
- `vector_math` - Geometric calculations and normalization for shape mission
- `path_parsing` - Path resampling and smoothing for shape mission
- `vibration` - Haptic feedback on shape mission failure
- `just_audio` - White noise audio playback in modes
- `wakelock_plus` - Screen wake lock during alarm ringing
- `permission_handler` - Request camera, notification, accessibility permissions
- `device_apps` - List installed apps for blocking configuration (Android)
- `app_usage` - App blocking detection (consider platform-specific alternatives)

### Utilities
- `freezed` - Immutable data classes
- `json_serializable` - JSON serialization
- `flutter_launcher_icons` - App icon generation
- `flutter_dotenv` - Environment variable handling (optional)

## Platform-Specific Notes

- **Android**: Primary platform; requires notification, camera, and **Accessibility Service** permissions for app blocking overlay
- **iOS**: Requires notification, camera permissions; app blocking may use **Screen Time API** (limited capabilities) or guided access suggestions
- **Web/Desktop**: Not supported for MVP (alarm scheduling and app blocking require mobile platform APIs)

## Important Implementation Notes

### Alarm Feature Details
1. **All AI validation is stubbed for MVP** - Image validation for mirror selfie uses `Future.delayed` with random success for prototyping
2. **Mission-based control flow with timeout** - Alarm pauses when user clicks "Start Mission", resumes if no activity detected in 30 seconds, user must retry from alarm ringing screen
3. **Max 3 missions per alarm** - UI enforces this limit in mission selection
4. **Three mission types only** - Mirror selfie, perfect shape, shake (water photo and repeat sentence removed from MVP)
5. **Alarm fires regardless of app state** - Alarm triggers even if app is closed or in background
6. **Alarm ringing screen is non-dismissible** - Back button disabled, user MUST either snooze or complete mission; exception: back button shown when waking early from snooze
7. **Day indicators use dot notation** - Multiple days show as M•T•W (dots above selected days), single day shows full name (e.g., "SUN")
8. **Extra load feature** - When enabled, alarm volume gradually increases from low to maximum device volume
9. **Mission selection modal** - Bottom sheet shows example, configuration, "Try Now" and "Save" buttons
10. **Add button placement** - Bottom-right corner of Alarms List screen
11. **Early wake from snooze** - Tapping a snoozed alarm card navigates to alarm ringing screen with `alarmId` query param; snooze button hidden in this mode
12. **One-time alarm date handling** - If selected time has passed today, alarm automatically schedules for tomorrow
13. **Alarm config persistence** - All mission screens save alarm config (sound, vibration, extraLoud) to SharedPreferences via `AlarmConfigSaver` for timeout resume
14. **Mission success cleanup** - `AlarmConfigSaver.clearForAlarm()` called after mission completes to remove stale SharedPreferences data

### Modes Feature Details
11. **Modes support both scheduling and timer-only** - Scheduled modes fire notifications at set times, timer-only modes can only be started manually via card tap
12. **Tap-to-start mode cards** - Tapping any mode card shows confirmation modal then starts the mode; no Quick Start section needed
13. **Confirmation modal design** - Compact, calm modal showing duration + end time on one line, soft red warning for strict mode, "Start" and "Cancel" buttons
14. **Active session protection** - If a mode session is already active, tapping another card shows snackbar "An active session is already running. active" instead of confirmation modal
15. **Three-dot menu access** - Edit and Delete actions moved to PopupMenuButton on each card; default modes (Sleep, Focus) show only Edit, custom modes show Edit + Delete
16. **Default mode name protection** - Sleep and Focus modes cannot have their names changed in settings (read-only field)
17. **Schedule display logic** - MTWTFSS day indicators and time only shown when schedule is enabled; completely hidden when disabled
18. **Strict mode persistence** - When strict mode enabled, in-mode screen persists even if app terminated; only timer completion exits mode
19. **App blocking requires platform permissions** - Android uses Accessibility Service, iOS has limited support (consider guided access instructions)
20. **In-mode screen overlays blocked apps** - When user tries to open blocked app, in-mode screen appears full-screen to prevent access
21. **Pause/Stop button visibility** - Hidden when strict mode enabled, visible otherwise
22. **Mute button always visible** - White noise can always be muted, even in strict mode
23. **White noise control card** - Mode Session screen shows Play/Pause buttons and a tap-to-open picker that reuses `SoundPickerModal`; changes made mid-session apply only to that session
24. **Name prefilling** - Sleep mode prefills "Sleep", Focus mode prefills "Focus", Custom requires user input
25. **Schedule OR timer, not both** - Mutually exclusive: either scheduled (time + days) OR timer-only (duration without schedule)
26. **Popup menu background** - Uses `surfaceContainerHighest` color for better visibility against card background

### Architecture & Development
27. **Modular architecture** - Each feature (alarm, missions, modes) independently testable with own providers/services
28. **Future-proof design** - AI services designed with interface-based approach for future API integration
29. **Dark theme only for MVP** - All UI must use theme values from `app/theme/` (no hardcoded colors/fonts/spacing)
30. **Unsaved changes guard** - `unsavedChangesProvider` tracks screens with unsaved edits; `ScaffoldWithNavBar` prompts before tab switch
31. **Navigation consistency** - go_router routes use `context.pop()`; modals/dialogs use `Navigator.of(context).pop()`
32. **Mode session reschedule** - After mode session completes, `ModeScheduleCoordinator.syncMode()` reschedules for next occurrence
