# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**WillUp** is a mission-based alarm clock app designed to train willpower and help users own their morning. The app forces users to complete real-world tasks (mirror selfie, shake phone, voice affirmations, etc.) to turn off alarms. It also includes pre-sleep and study modes with app blocking and white noise playback.

- **Tagline:** Train your will. Own your morning.
- **Framework:** Flutter 3.35.5 (stable channel)
- **Dart SDK:** ^3.9.2
- **Primary Platforms:** iOS and Android
- **State Management:** Riverpod (to be implemented)
- **Navigation:** go_router (to be implemented)
- **Current Status:** Initial development stage (default Flutter template)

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
│   ├── alarm/           # Core alarm scheduling and triggering
│   ├── missions/        # Mission engine (shake, selfie, water, voice)
│   ├── pre_sleep/       # Pre-sleep mode and routines
│   ├── study_mode/      # Study mode with app blocking
│   ├── settings/        # User preferences and configuration
│   └── onboarding/      # First-time user experience
├── shared/              # Shared widgets and utilities
├── core/
│   ├── services/        # Business logic services (AI validation, notifications)
│   ├── models/          # Data models (Mission, Alarm, etc.)
│   └── utils/           # Helper functions and constants
└── app/
    ├── theme/           # App theming and branding
    └── router.dart      # go_router configuration

test/
  widget_test.dart       # Widget tests

Platform-specific:
android/                 # Android native code (alarm permissions, accessibility service)
ios/                     # iOS native code (notification handling)
web/                     # Web platform code
linux/                   # Linux platform-specific code
macos/                   # macOS platform-specific code
windows/                 # Windows platform-specific code
```

### Current Structure

```
lib/
  main.dart              # Default Flutter counter app template
test/
  widget_test.dart       # Basic counter widget test
```

## Code Architecture

### Core Concepts

WillUp is built around a **mission-based alarm flow**:
 `Alarm rings → Users are asked to completes tasks → Alarm pause (will start ringing if no action detected in 30 seconds) -> Tasks validated → Alarm stops`
### Key Components (Planned)
#### Theming
-  Only dark theme for MVP, for all UI use the theme to make sure design is consistent throughout the whole app 
#### Alarm System
- **AlarmSchedulingEngine**: Uses `flutter_local_notifications` to schedule alarms that trigger even when app is backgrounded or killed
- **AlarmScreen**: Full-screen UI with wake lock, non-dismissable notification, back button disabled
- **Mission Progress Tracker**: Shows completion status of all required missions

#### Mission Engine
Four mission types for MVP:
1. **Shake Mission**: Count accelerometer shake events (target: 50 shakes, configurable)
2. **Mirror Selfie Mission**: Capture front-facing selfie, validate with AI stub
3. **Water Photo Mission**: Capture image of water glass, validate with AI stub
4. **Voice Affirmation Mission**: Record and match 3 motivational sentences using speech-to-text

#### AI Integration (Stubbed for MVP)
- **AIValidationService**: Stubbed methods for image validation with simulated latency
- **AffirmationGenerator**: Hardcoded pool of 10-20 motivational sentences, randomly selected
- **VoiceValidator**: Speech-to-text + string similarity matching (≥70% threshold)

#### Pre-Sleep Mode
- **Alarm based**: Fires an notification to user on a set up time, user click notification to start pre-sleep mode
- **App Blocking**: Custom overlay blocking specified apps (future: Android Accessibility Service)
- **White Noise Player**: Uses `just_audio` for looping audio playback with timer

#### Study Mode
- **App Blocking**: Custom overlay blocking specified apps (future: Android Accessibility Service)
- **White Noise Player**: Uses `just_audio` for looping audio playback with timer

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

### Unit Tests
- Test mission logic (e.g., `Mission.complete()`)
- Test shake counter algorithm
- Test affirmation matching (string similarity)
- Test AI validation service stubs

### Widget Tests
- Test `AlarmScreen` UI and mission flows
- Simulate shake events and verify completion
- Simulate voice transcription and match validation

### Integration Tests
- Test full alarm lifecycle: schedule → trigger → mission → dismiss
- Ensure app handles backgrounding/resuming during missions
- Verify wake lock and notification persistence

## Key Dependencies

### Core Packages (Planned)
- `riverpod` / `hooks_riverpod` - State management
- `go_router` - Navigation and routing
- `flutter_local_notifications` - Alarm scheduling
- `shared_preferences` - User settings persistence

### Mission-Specific Packages
- `shake` - Shake detection for mission
- `camera` / `image_picker` - Camera access for selfie and water missions
- `speech_to_text` - Voice affirmation transcription
- `just_audio` - White noise audio playback
- `wakelock` - Screen wake lock during alarm

### Utilities
- `freezed` - Immutable data classes
- `json_serializable` - JSON serialization
- `flutter_launcher_icons` - App icon generation
- `flutter_dotenv` - Environment variable handling (optional)

## Platform-Specific Notes

- **Android**: Primary platform; requires notification and accessibility permissions for app blocking
- **iOS**: Requires proper notification and camera permissions; TestFlight for testing
- **Web/Desktop**: Available but not primary targets for MVP (focus on mobile)

## Important Implementation Notes

1. **All AI validation is stubbed for MVP** - Image and voice validation uses `Future.delayed` with random success for prototyping
2. **Mission-based control flow** - Alarm cannot be dismissed (but will be paused when user are doing mission, if no action detected, alarm will resume) until all assigned missions are completed
3. **Modular architecture** - Each feature should be independently testable
4. **Future-proof design** - AI services designed with real API integration in mind
