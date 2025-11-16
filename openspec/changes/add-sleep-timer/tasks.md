# Tasks: Add Sleep Timer Feature

**Change ID:** `add-sleep-timer`

## Overview

This document outlines the implementation tasks for adding the sleep timer feature to WillUp. Tasks are ordered by dependency and designed to deliver incremental user-visible progress.

## Task List

### Phase 1: Foundation & Dependencies

#### Task 1: Add Lottie package dependency and configure assets
**Deliverable:** Lottie package and animation asset configured
- Add `lottie: ^3.1.0` to `pubspec.yaml` dependencies
- Verify `assets/sleepTimer/nap.json` file exists in project
- Add `assets/sleepTimer/` to `pubspec.yaml` assets section:
  ```yaml
  flutter:
    assets:
      - assets/sleepTimer/
  ```
- Run `flutter pub get`
- Verify package resolves correctly and asset is bundled

**Validation:** Package appears in pubspec.lock, asset file accessible, no version conflicts

**Dependencies:** None

---

#### Task 2: Create feature directory structure
**Deliverable:** Feature scaffold with empty files
- Create `lib/features/sleep_timer/` directory
- Create subdirectories: `presentation/`, `domain/`, `providers/`, `services/`
- Create `presentation/widgets/` subdirectory (for RoundedTimerDisplay only)
- Add README.md explaining sleep timer feature and code reuse from Modes

**Validation:** Directory structure exists and follows feature-first pattern

**Dependencies:** None

---

#### Task 3: Implement sleep timer data model
**Deliverable:** `SleepTimer` domain model with JSON serialization
- Create `lib/features/sleep_timer/domain/sleep_timer.dart`
- Define `SleepTimer` class with fields: id, duration, startedAt, playWhiteNoise, whiteNoiseSound, whiteNoiseVolume
- Add computed properties: `isActive`, `remaining`, `elapsed`, `isComplete`
- Implement `copyWith`, `toJson`, `fromJson` methods
- Add unit tests for model calculations

**Validation:** Tests pass for remaining time calculation, isComplete status

**Dependencies:** Task 2

---

#### Task 4: Create media controller service interface
**Deliverable:** Platform channel for external media control
- Create `lib/features/sleep_timer/services/media_controller_service.dart`
- Define abstract interface with `stopAllMedia()` and `isSupported` getter
- Create `lib/features/sleep_timer/services/media_controller_service_impl.dart` with stub implementation
- Add platform-specific implementation files (to be completed in Phase 3)

**Validation:** Service interface compiles, stub returns false for `isSupported`

**Dependencies:** Task 2

---

### Phase 2: Core Timer Logic & State Management

#### Task 5: Implement sleep timer controller
**Deliverable:** Riverpod controller managing timer state (pattern based on ModeSessionController)
- Create `lib/features/sleep_timer/domain/sleep_timer_controller.dart`
- Create `lib/features/sleep_timer/providers/sleep_timer_provider.dart`
- Implement state machine: IDLE ⟷ ACTIVE (single page, state changes only)
- Add methods: `start(duration, playWhiteNoise, sound, volume)`, `stop()`, `complete()`
- Integrate with `Timer.periodic` for countdown updates (1 second interval)
- Calculate `remaining`, `elapsed`, and `progress` (0.0 to 1.0) in state
- Add unit tests for state transitions

**Validation:** Tests pass for start, stop, completion flows

**Dependencies:** Task 3, Task 4

---

#### Task 6: Integrate white noise playback
**Deliverable:** Sleep timer plays WillUp white noise (reuses Modes implementation)
- Import existing `WhiteNoisePlaybackController` from `lib/features/modes/domain/white_noise_playback_controller.dart`
- Import `whiteNoisePlaybackControllerProvider` from `lib/features/modes/providers/white_noise_playback_provider.dart`
- Update sleep timer controller to call `prepareFromSound()` on start
- Call `play()` when timer starts (if white noise selected)
- Call `stopAndReset()` on early stop or completion
- Add integration test for white noise playback during timer

**Validation:** White noise plays when timer starts with playWhiteNoise=true, stops on completion/early stop

**Dependencies:** Task 5

---

#### Task 7: Implement completion notification
**Deliverable:** Notification shown when timer completes
- Use existing `NotificationService` from core
- Add notification channel for sleep timer (Android)
- Trigger notification in controller when timer completes
- Add notification tap handling to navigate back to app

**Validation:** Notification appears when timer completes, tapping opens app

**Dependencies:** Task 5

---

### Phase 3: Platform-Specific Media Control

#### Task 8: Implement Android media controller
**Deliverable:** Android native code stops external media
- Create `android/app/src/main/kotlin/com/willup/MediaControllerChannel.kt`
- Implement `stopAllMedia()` using `MediaSessionManager`
- Add notification listener permission check
- Add permission request flow with settings navigation
- Wire up method channel to Dart service

**Validation:** Sleep timer stops Spotify/YouTube when timer completes on Android

**Dependencies:** Task 4

**Note:** Requires testing with real apps (Spotify, YouTube, Netflix)

---

#### Task 9: Implement iOS media controller
**Deliverable:** iOS native code attempts to stop external media
- Create `ios/Runner/MediaControllerChannel.swift`
- Implement `stopAllMedia()` using `MPRemoteCommandCenter`
- Wire up method channel to Dart service
- Document iOS limitations in code comments

**Validation:** Sleep timer sends stop command on iOS (best-effort)

**Dependencies:** Task 4

**Note:** iOS media control is limited; document expected behavior

---

### Phase 4: User Interface

#### Task 10: Create rounded timer display widget
**Deliverable:** Custom circular timer component with Lottie integration
- Create `lib/features/sleep_timer/presentation/widgets/rounded_timer_display.dart`
- Implement circular widget with:
  - Outer stroke border (for progress animation)
  - Inner timer text display (MM:SS or HH:MM:SS format with tabular figures)
  - Tap handler to open duration picker modal
- Add `CustomPainter` for circular progress stroke animation
- Apply dark theme styling
- Add widget tests

**Validation:** Widget renders, displays time, progress animates correctly, tap opens modal (when enabled)

**Dependencies:** Task 1, Task 2

---

#### Task 11: Create sleep timer page (single page for idle and active states)
**Deliverable:** Main sleep timer page with state-based UI
- Create `lib/features/sleep_timer/presentation/sleep_timer_page.dart`
- **Music Selection Section:**
  - Use two `OptionCard` widgets from `shared/widgets/option_card.dart`
  - Option 1: "Play WillUp White Noise" with music icon
  - Option 2: "Use External Music" with library icon
  - Implement radio button behavior (mutual exclusion)
  - When white noise selected and tapped again: open `SoundPickerModal` (type: whiteNoise)
  - Update subtitle with selected sound name
- **Timer Section:**
  - Use `RoundedTimerDisplay` widget
  - onTap: Show duration picker modal (same pattern as `mode_setting_screen.dart:129-182`)
  - Use `CupertinoTimerPicker` in modal bottom sheet
- **Lottie Animation:**
  - Add `Lottie.asset('assets/sleepTimer/nap.json', repeat: true)` widget
  - Wrap in SizedBox for size control (e.g., width: 200, height: 200)
  - Center below timer, continuous looping
  - Import: `import 'package:lottie/lottie.dart';`
- **Play/Stop Button:**
  - Large icon button (80-100 size)
  - Idle state: `Icons.play_circle_filled`
  - Active state: `Icons.stop_circle`
  - onTap: Calls controller `start()` or `stop()`
- **State Management:**
  - Watch `sleepTimerProvider` for state changes
  - Gray out music cards when active
  - Disable timer tap when active
  - Swap Play/Stop icon based on state
  - Update timer display every second
- Apply dark theme and Material Design
- Add widget tests

**Validation:** Page renders in idle state, transitions to active state, all interactions work

**Dependencies:** Task 5, Task 10

---

### Phase 5: Navigation Integration

#### Task 12: Add sleep timer route to router
**Deliverable:** Navigation route for sleep timer page
- Update `lib/app/router.dart`
- Add `/sleep-timer` route for sleep timer page (single route, no separate active screen)
- Test navigation: bottom nav -> sleep timer page

**Validation:** Route navigates correctly, page loads

**Dependencies:** Task 11

---

#### Task 13: Add sleep timer to bottom navigation
**Deliverable:** Sleep timer tab in bottom nav bar
- Update `lib/app/widgets/scaffold_with_nav_bar.dart`
- Add "Sleep Timer" tab between Missions and Modes
- Add appropriate icon (e.g., `Icons.bedtime` or `Icons.nightlight`)
- Ensure tab index updates to accommodate new tab
- Test tab switching preserves timer state

**Validation:** Bottom nav shows 5 tabs (Alarms, Missions, Sleep Timer, Modes, Settings), sleep timer tab navigates correctly

**Dependencies:** Task 12

---

### Phase 6: Polish & Edge Cases

#### Task 14: Handle app lifecycle during timer
**Deliverable:** Timer behavior when app backgrounded
- Add `AppLifecycleListener` to sleep timer page
- Continue timer countdown when app backgrounded (foreground timer only for MVP)
- Delegate white noise lifecycle handling to `WhiteNoisePlaybackController` (already handles this)
- Add integration test for lifecycle handling

**Validation:** Timer continues when app backgrounded, white noise handles lifecycle correctly

**Dependencies:** Task 11

**Note:** For MVP, timer stops if app is killed. Persistence can be added later.

---

#### Task 15: Add error handling and edge cases
**Deliverable:** Graceful error handling
- Handle white noise playback failure (show error, continue timer)
- Handle external media stop failure (log warning, show notification anyway)
- Handle notification permission denied (timer completes, no notification)
- Add user-facing error messages
- Add error recovery flows

**Validation:** App handles errors gracefully, no crashes

**Dependencies:** Task 6, Task 7, Task 8, Task 9

---

#### Task 16: Accessibility improvements
**Deliverable:** Screen reader support and high contrast
- Add semantic labels to all interactive elements
- Ensure countdown display is readable by screen readers
- Test with TalkBack (Android) and VoiceOver (iOS)
- Verify high contrast for countdown text
- Add accessibility unit tests

**Validation:** Screen readers announce timer state, all buttons accessible

**Dependencies:** Task 11

---

### Phase 7: Testing & Documentation

#### Task 17: Integration testing
**Deliverable:** Full flow integration tests
- Test: Start timer with white noise -> completes -> notification shown
- Test: Start timer without audio -> completes -> notification shown
- Test: Start timer -> stop early -> returns to page (no external media stop)
- Test: Start timer -> app backgrounded -> returns -> timer still running
- Test: External media control (manual testing with Spotify/YouTube/Netflix)

**Validation:** All integration tests pass on Android and iOS

**Dependencies:** All previous tasks

---

#### Task 18: Update project documentation
**Deliverable:** Documentation for sleep timer feature
- Update `CLAUDE.md` with sleep timer information
- Add sleep timer section to README (if exists)
- Document platform-specific media control limitations
- Document required permissions (notification listener on Android)
- Add code comments for complex logic

**Validation:** Documentation is clear and accurate

**Dependencies:** Task 17

---

#### Task 19: Final validation and cleanup
**Deliverable:** Production-ready feature
- Run `flutter analyze` and fix all issues
- Run `dart format .` to format code
- Run full test suite and ensure all tests pass
- Test on physical Android and iOS devices
- Test with real music apps (Spotify, YouTube, Netflix)
- Verify dark theme consistency
- Remove debug code and print statements

**Validation:** No lint errors, all tests pass, feature works on devices

**Dependencies:** All previous tasks

---

## Parallelizable Work

The following tasks can be worked on in parallel:

- **Group A (Foundation):** Tasks 1, 2 can be done in parallel
- **Group B (Data & Services):** Tasks 3, 4 can be done in parallel
- **Group C (Platform Implementations):** Tasks 8, 9 can be done in parallel
- **Group D (UI):** Task 10 independent, then Task 11 depends on it

## Estimated Effort

- **Phase 1:** 1-2 hours (adding Lottie package + directory setup)
- **Phase 2:** 4-6 hours (controller, white noise integration, notifications)
- **Phase 3:** 6-8 hours (requires platform-specific testing with real apps)
- **Phase 4:** 5-7 hours (rounded timer widget + single-page implementation with Lottie)
- **Phase 5:** 1-2 hours (navigation integration)
- **Phase 6:** 3-4 hours (lifecycle, error handling, accessibility)
- **Phase 7:** 3-5 hours (integration tests, documentation, cleanup)

**Total Estimated Effort:** 23-34 hours (unchanged, but distribution adjusted for code reuse)

## Success Metrics

Upon completion, the following should be true:

- [ ] Lottie package integrated (v3.1.0+)
- [ ] Lottie asset configured in pubspec.yaml (assets/sleepTimer/)
- [ ] Sleep timer accessible from bottom navigation (5th tab between Missions and Modes)
- [ ] User can select music option using OptionCard widgets (radio button style)
- [ ] User can open white noise sound picker when white noise option selected
- [ ] User can configure duration by tapping rounded timer component (CupertinoTimerPicker modal)
- [ ] Rounded timer component displays configured duration
- [ ] Lottie sleep animation (nap.json) displays from local asset and loops smoothly with repeat: true
- [ ] Play button starts timer, changes to Stop button, page transitions to active state
- [ ] Music selection cards gray out during active state
- [ ] Timer displays accurate countdown in rounded component every second
- [ ] Circular progress animates on rounded timer border
- [ ] White noise plays during timer (if selected) using WhiteNoisePlaybackController
- [ ] Stop button stops timer early, returns to idle state (does NOT stop external media)
- [ ] Timer completion stops WillUp white noise
- [ ] Timer completion attempts to stop external media (Android/iOS)
- [ ] Timer completion shows notification
- [ ] Notification tap opens app to sleep timer page
- [ ] Page state persists correctly during tab switches
- [ ] No lint errors or test failures
- [ ] Feature works on Android and iOS devices
- [ ] UI follows dark theme and Material Design
- [ ] Code reuses Modes patterns (duration picker modal, white noise controller, session pattern)
- [ ] Accessibility support (screen readers, high contrast)
