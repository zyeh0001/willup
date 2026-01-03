# Project Context

## Purpose
**WillUp** is a mission-based alarm clock app designed to train willpower and help users own their morning.

**Tagline:** Train your will. Own your morning.

**Core Features:**
1. **Mission Alarms**: Alarms that require completing real-world tasks (mirror selfie, shake phone, draw perfect shape) before dismissal
2. **Modes**: Sleep, Focus, and custom modes with app blocking, white noise, and do-not-disturb capabilities

**Current Status:** Active development - Phase 1 mission system COMPLETE (mirror photo mission fully integrated)

## Tech Stack
- **Framework:** Flutter 3.35.5 (stable channel)
- **Language:** Dart SDK ^3.9.2
- **Primary Platforms:** iOS and Android (mobile-only)
- **State Management:** Riverpod 3.0
- **Navigation:** go_router
- **Data Models:** freezed (immutable data classes)
- **Serialization:** json_serializable
- **UI:** Material Design with dark theme only for MVP

**Key Dependencies:**
- `flutter_local_notifications` - Alarm scheduling
- `shared_preferences` - User settings persistence
- `camera` / `image_picker` - Mirror selfie mission
- `vector_math` - Geometric calculations for shape mission (transitive dependency)
- `vibration` - Haptic feedback for shape mission failure
- `shake` - Shake detection mission
- `just_audio` - White noise audio playback
- `wakelock_plus` - Screen wake lock during alarm ringing
- `permission_handler` - Camera, notification, accessibility permissions
- `device_apps` - List installed apps for blocking (Android)

## Project Conventions

### Code Style
- **Formatting:** Use `dart format .` for consistent formatting
- **Linting:** Enforced via `flutter_lints` package (analysis_options.yaml)
- **Analysis:** Run `flutter analyze` before committing
- **Auto-fixes:** Use `dart fix --apply` for auto-fixable issues
- **Theme Usage:** All UI must use theme values from `app/theme/` - NO hardcoded colors/fonts/spacing
- **Dark Theme Only:** MVP uses dark theme exclusively

### Architecture Patterns
- **Feature-First Modular Architecture:** Each feature (alarm, missions, modes) has its own folder with presentation/, models/, providers/, services/
- **State Management:** Riverpod for global state (alarm status, mission progress, user settings)
- **Feature-Based Providers:** Each module has dedicated providers
- **Immutable Models:** Using `freezed` for all data classes
- **Separation of Concerns:**
  - `presentation/` - UI screens and widgets
  - `models/` - Data models and DTOs
  - `providers/` - State management
  - `services/` - Business logic and platform integrations
- **Stubbed AI Services:** Designed with interface-based approach for future API integration
- **Mission-Based Control Flow:** Alarms pause during mission execution, resume on timeout

### Testing Strategy
**Note:** No test requirements needed for MVP

**Unit Tests:**
- Mission logic (shake counter, shape matching accuracy, selfie validation stubs)
- 30-second inactivity timer and alarm resume behavior
- Alarm model validation (max 3 missions, days configuration)
- Mode scheduling logic (schedule vs timer-only modes)
- App blocking detection and overlay trigger

**Widget Tests:**
- Alarms List UI (card display, day indicators M•T•W pattern)
- Edit/Create Alarm flows and mission selection
- Alarm Ringing Screen with snooze/start mission buttons
- Mission Execution screens for all three mission types
- Modes List UI with tap-to-start cards and three-dot menus

**Integration Tests:**
- Full alarm lifecycle: schedule → trigger → pause → timeout → resume → completion
- Mode lifecycle: notification → activation → app blocking → white noise → timer completion
- Strict mode: app termination handling, persistent blocking

### Git Workflow
**Current Branch:** 001-alarm-missions-phase
**Main Branch:** (to be specified)

## Domain Context

### Mission-Based Alarm Flow
`Alarm rings → User clicks "Start Mission" → Alarm pauses → 30-second inactivity timer starts → User completes mission → Mission validated → Alarm dismissed`

**Timeout Behavior:** If no mission activity detected within 30 seconds, alarm resumes ringing and user returns to alarm ringing screen. User must click "Start Mission" again to retry.

### Modes System Flow
**Scheduled Mode:** `Time matches schedule → Notification fires → User clicks notification → In-mode screen shown → Mode runs with app blocking/white noise/DND → Timer ends → Mode exits`

**Tap-to-Start Mode:** `User taps mode card → Confirmation modal shows duration, end time, and warnings → User taps "Start" → In-mode screen shown immediately → Mode runs → Timer ends or user stops → Mode exits`

**Note:** Any mode can be started by tapping its card, regardless of whether it has a schedule configured. If An active session is already running. active, tapping another card shows "An active session is already running. active" snackbar.

### Mission Types (MVP)
1. **Mirror Selfie Mission** - Front-facing camera capture, AI validation (stubbed with random success) - IMPLEMENTED
2. **Perfect Shape Mission** - Draw a shape (circle, triangle, square) in one continuous stroke with configurable accuracy threshold (60-90%) - IMPLEMENTED
3. **Shake Mission** - Accelerometer-based shake detection (configurable target, default 50) - IMPLEMENTED

### Mode Types
1. **Sleep Mode** - Name prefilled as "Sleep" (read-only for default mode)
2. **Focus Mode** - Name prefilled as "Focus" (read-only for default mode)
3. **Custom Mode** - User-defined name

**Mode Configuration:**
- Schedule (time + days) OR timer-only (duration without schedule) - mutually exclusive
- App blocking (requires accessibility permission)
- White noise (sound + volume)
- Do Not Disturb toggle
- Strict mode (disables pause/stop, persists through app termination)

## Important Constraints

### Technical Constraints
1. **Mobile-Only:** Web/Desktop not supported for MVP (alarm scheduling and app blocking require mobile platform APIs)
2. **Platform Permissions:**
   - Android: notification, camera, Accessibility Service (for app blocking overlay)
   - iOS: notification, camera, Screen Time API (limited app blocking capabilities)
3. **Max 3 Missions per Alarm:** UI enforces this limit
4. **Non-Dismissible Alarm Screen:** Back button disabled, user MUST snooze or complete mission
5. **Wake Lock Required:** Screen stays on during alarm ringing
6. **Persistent State:** 30-second idle timer state persists across app force-close using shared_preferences

### Business Constraints
1. **AI Validation Stubbed:** All AI validation uses `Future.delayed` with random success for MVP
2. **Dark Theme Only:** MVP does not include light theme
3. **Material Design:** Following Material Design guidelines
4. **Minimal Bright Theme:** Color palette limited to white/yellow/blue

### UI/UX Constraints
1. **Day Indicators:** Multiple days show as M•T•W (dots above selected days), single day shows full name (e.g., "SUN")
2. **Add Button Placement:** Bottom-right corner of Alarms List screen
3. **Mission Selection Modal:** Bottom sheet with example, configuration, "Try Now" and "Save" buttons
4. **In-Mode Screen Overlay:** Appears full-screen when user tries to open blocked app
5. **Strict Mode:** Pause/Stop buttons hidden when strict mode enabled, only mute button visible

## External Dependencies

### Platform-Specific Services
- **Android Accessibility Service:** Required for app blocking overlay
- **iOS Screen Time API:** Limited app blocking (or guided access instructions as fallback)
- **OS System Ringtones:** Default alarm sounds from device
- **Local Music Library:** User's music for custom alarm sounds

### Future API Integrations (Post-MVP)
- **AI Validation Service:** For mirror selfie validation (currently stubbed)

### Device Capabilities
- **Camera:** Front-facing camera for mirror selfie mission
- **Accelerometer:** For shake detection mission
- **Touch Screen:** For shape drawing mission
- **Audio Playback:** For alarm sounds and white noise
- **Vibration Motor:** For alarm vibration
- **Notification System:** For scheduled mode notifications
