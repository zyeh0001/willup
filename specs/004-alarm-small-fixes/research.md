# Research: Alarm Time Picker and Permission Setup Fixes

**Feature**: 004-alarm-small-fixes
**Date**: 2025-10-20
**Status**: Complete

## Overview

This document captures research findings for two key problems:
1. Time picker infinite scroll limitation when creating new alarms
2. Permission setup flow extraction and reusability

## Research Task 1: Time Picker Widget Analysis

**Question**: What's the difference between CupertinoTimerPicker and CupertinoDatePicker for time selection, and which provides infinite scroll?

**Context**:
Current implementation uses `CupertinoTimerPicker` in `lib/features/alarm/presentation/widgets/time_picker_modal.dart:65-77`. When creating a new alarm with default time 8:00 AM, users report scroll limitations in one direction only. Editing existing alarms works correctly.

**Findings**:

1. **CupertinoTimerPicker**:
   - Purpose: Selecting duration/countdown timers (e.g., "2 hours 30 min")
   - Display: Shows relative time spans ("X hours Y min")
   - Scroll behavior: Limited range based on `initialTimerDuration`
   - Use case: Countdown timers, stopwatch duration selection
   - Problem: When initialized with specific duration (e.g., 8 hours), scroll range is bounded relative to that starting point

2. **CupertinoDatePicker (mode: time)**:
   - Purpose: Selecting absolute clock times for scheduling
   - Display: Shows 12/24-hour format with AM/PM indicator
   - Scroll behavior: Infinite bidirectional scroll by design (wraps around 12/24 hours)
   - Use case: Alarm clocks, calendar time selection, scheduling
   - Benefit: Designed for circular time selection, no bounded ranges

**Root Cause of Current Bug**:
```dart
CupertinoTimerPicker(
  mode: CupertinoTimerPickerMode.hm,
  initialTimerDuration: Duration(hours: 8, minutes: 0), // ← Problem: Creates bounded range
  ...
)
```
The TimerPicker interprets `initialTimerDuration` as a starting point for a duration countdown, creating a finite scroll range rather than a circular clock interface.

**Decision**: Replace `CupertinoTimerPicker` with `CupertinoDatePicker` configured as follows:

```dart
CupertinoDatePicker(
  mode: CupertinoDatePickerMode.time,
  use24hFormat: false,  // 12-hour format with AM/PM
  initialDateTime: DateTime(2000, 1, 1, hour, minute),  // Only time component matters
  onDateTimeChanged: (DateTime dateTime) {
    // Extract hour and minute from dateTime
  },
)
```

**Alternatives Considered**:
- **Custom scroll wheel implementation**: Rejected due to complexity and maintenance overhead
- **Third-party time picker packages**: Rejected to minimize dependencies per constitution principle V (MVP Simplicity)
- **Material TimePicker**: Rejected to maintain iOS-style design consistency

**Rationale**: CupertinoDatePicker.time mode is the standard Flutter widget for alarm/scheduling time selection with built-in infinite scroll. It's actively maintained by the Flutter team and matches iOS platform conventions.

**References**:
- Flutter API: CupertinoDatePicker (https://api.flutter.dev/flutter/cupertino/CupertinoDatePicker-class.html)
- Flutter API: CupertinoTimerPicker (https://api.flutter.dev/flutter/cupertino/CupertinoTimerPicker-class.html)

---

## Research Task 2: Permission Lifecycle Handling

**Question**: How to detect permission state changes when app resumes from system settings?

**Context**:
Alarm permission flow requires navigating users to system settings to grant permissions. When users return to the app, we need to detect whether they actually granted the permission or just dismissed settings without action.

**Findings**:

1. **WidgetsBindingObserver Pattern**:
   - Flutter provides `WidgetsBindingObserver` mixin for lifecycle events
   - `didChangeAppLifecycleState(AppLifecycleState state)` fires on state transitions
   - Relevant states: `resumed` (app comes to foreground), `paused` (app goes to background)

2. **Existing Implementation in Codebase**:
   - Modes feature already implements this pattern in `/lib/features/modes/presentation/app_blocker/permission_onboarding_flow.dart:73-77`
   - Pattern:
     ```dart
     @override
     void didChangeAppLifecycleState(AppLifecycleState state) {
       if (state == AppLifecycleState.resumed) {
         _refreshSnapshot();  // Re-check permissions
       }
     }
     ```

3. **Permission Re-Check Flow**:
   - User taps "Grant" button → `permission_handler` opens system settings
   - App enters `paused` state
   - User grants/denies permission in settings, returns to app
   - App enters `resumed` state → `didChangeAppLifecycleState` fires
   - Call `permission_handler.checkPermissionStatus()` again
   - Update UI based on new permission state

**Decision**: Use `WidgetsBindingObserver` mixin with `didChangeAppLifecycleState` to refresh permission snapshot when app resumes from settings.

**Implementation Strategy**:
1. Permission wizard widget implements `WidgetsBindingObserver`
2. Register observer in `initState()`: `WidgetsBinding.instance.addObserver(this)`
3. Unregister in `dispose()`: `WidgetsBinding.instance.removeObserver(this)`
4. On `AppLifecycleState.resumed`, call permission refresh callback
5. Update granted permissions set and UI accordingly

**Alternatives Considered**:
- **Polling with Timer**: Rejected due to battery drain and unnecessary overhead
- **Platform channels with broadcast receivers**: Rejected as over-engineered for MVP
- **Navigator pop callback**: Insufficient (doesn't detect actual settings navigation)

**Rationale**: This is the established Flutter pattern for handling app lifecycle transitions, already proven in the modes feature codebase. It's reliable, performant, and follows Flutter best practices.

**References**:
- Existing implementation: `/lib/features/modes/presentation/app_blocker/permission_onboarding_flow.dart`
- Flutter API: WidgetsBindingObserver (https://api.flutter.dev/flutter/widgets/WidgetsBindingObserver-class.html)

---

## Research Task 3: Shared Component Extraction

**Question**: How to extract modes permission UI to shared module without breaking existing modes feature?

**Context**:
User requirement: "Make this permission setup as a shared feature among the project, as I will have the same flow to ask for permission in the onboarding of the app."

**Current State Analysis**:
- Modes permission components: `/lib/features/modes/presentation/app_blocker/permission_steps.dart`, `permission_onboarding_flow.dart`, `app_blocker_setup_wizard.dart`
- Tight coupling to app blocker domain:
  - `AppBlockerPermissionStep` model (feature-specific)
  - `PermissionSnapshot` from modes domain (`/lib/features/modes/domain/permission_snapshot.dart`)
  - `AppBlockerSessionManager` dependency

**Extraction Strategy**:

1. **Create Generic Shared Models**:
   - Extract `PermissionStep` to `lib/shared/permissions/models/permission_step.dart`
   - Generalize `PermissionSnapshot` to `lib/shared/permissions/models/permission_snapshot.dart`
   - Remove app-blocker-specific fields, keep core: key, title, description, optional flag

2. **Create Generic Permission Wizard Widget**:
   - New widget: `lib/shared/permissions/widgets/permission_wizard.dart`
   - API surface:
     ```dart
     class PermissionWizard extends StatefulWidget {
       final List<PermissionStep> steps;
       final Future<PermissionSnapshot> Function() checkPermissions;
       final Future<PermissionSnapshot> Function(List<String> keys) requestPermissions;
       final VoidCallback? onComplete;
       final bool dismissible;
     }
     ```
   - Widget owns UI logic, callers provide permission checking/requesting callbacks

3. **Refactor Modes Feature to Use Shared Widget**:
   - Create `appBlockerPermissionSteps` constant using shared `PermissionStep` model
   - Replace `_AppBlockerPermissionFlow` with `PermissionWizard` instance
   - Pass app-blocker-specific callbacks (uses existing `AppBlockerSessionManager`)

4. **Create Alarm Permission Configuration**:
   - `lib/features/alarm/models/alarm_permission_steps.dart` defines alarm-specific steps
   - Uses shared `PermissionStep` model
   - Steps: notification, exactAlarm, camera, microphone

**Dependency Inversion Diagram**:
```
Before:
┌──────────────────────────────┐
│ permission_onboarding_flow   │
│ (modes-specific UI)          │
├──────────────────────────────┤
│ AppBlockerPermissionStep     │
│ AppBlockerSessionManager     │
└──────────────────────────────┘

After:
┌──────────────────────────────┐
│ lib/shared/permissions/      │
│ PermissionWizard (generic)   │
│ PermissionStep (generic)     │
└──────────┬───────────────────┘
           │ depends on (interface)
           ▼
    ┌──────────────┐  ┌────────────────┐
    │ Modes        │  │ Alarm          │
    │ Permission   │  │ Permission     │
    │ Config       │  │ Config         │
    └──────────────┘  └────────────────┘
```

**Migration Path**:
1. Create shared models and widget (new code, no breaking changes)
2. Test shared widget with alarm feature first
3. Refactor modes feature to use shared widget (internal refactor, no API changes)
4. Remove old modes-specific permission UI code after verification

**Decision**: Extract generic `PermissionWizard` widget to `lib/shared/permissions/` with callback-based architecture. Feature-specific permission steps configurations live in their respective feature modules.

**Alternatives Considered**:
- **Duplicate code for alarms**: Rejected to avoid maintenance burden and violate DRY principle
- **Abstract class inheritance**: Rejected in favor of composition (callbacks more flexible)
- **Provider-based dependency injection**: Deferred for simplicity; callbacks sufficient for MVP

**Rationale**: Dependency inversion keeps shared code generic and testable. Callback-based API allows each feature to provide its own permission checking/requesting logic while reusing UI. Supports future onboarding requirement without modification.

**References**:
- Existing modes implementation: `/lib/features/modes/presentation/app_blocker/`
- Flutter composition patterns: https://flutter.dev/docs/development/ui/layout

---

## Research Task 4: Platform Permission Behaviors

**Question**: What are platform-specific considerations for alarm permissions?

**Context**:
Alarms require 8 different Android/iOS permissions with varying request mechanisms:
- POST_NOTIFICATIONS
- SCHEDULE_EXACT_ALARM (Android 12+)
- WAKE_LOCK
- USE_FULL_SCREEN_INTENT
- VIBRATE
- SYSTEM_ALERT_WINDOW
- CAMERA
- RECORD_AUDIO (microphone)

**Findings**:

### Android Permission Types

1. **Runtime Permissions** (request via `permission_handler`):
   - `POST_NOTIFICATIONS` (Android 13+ / API 33+): Must explicitly request
   - `CAMERA`: Shows system dialog on first request
   - `RECORD_AUDIO`: Shows system dialog on first request
   - Behavior: Denied → Can re-prompt. "Don't ask again" checked → Must use settings

2. **Special Permissions** (require custom settings intent):
   - `SCHEDULE_EXACT_ALARM` (Android 12+ / API 31+):
     - Intent: `Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM`
     - Cannot request via standard permission dialog
     - User navigates to settings screen to toggle
   - `SYSTEM_ALERT_WINDOW`:
     - Intent: `Settings.ACTION_MANAGE_OVERLAY_PERMISSION`
     - Required for overlay screens (modes in-mode screen, alarm ringing screen)

3. **Manifest-Only Permissions** (auto-granted, no runtime request):
   - `WAKE_LOCK`: Declared in AndroidManifest.xml, automatically granted
   - `USE_FULL_SCREEN_INTENT`: Declared in manifest, auto-granted
   - `VIBRATE`: Declared in manifest, auto-granted
   - `DISABLE_KEYGUARD`: Declared in manifest, auto-granted

### iOS Permission Types

1. **Runtime Permissions**:
   - Notifications: System dialog on first request, then requires settings navigation
   - Camera: System dialog with "Don't Allow" / "Allow"
   - Microphone: System dialog with "Don't Allow" / "Allow"

2. **Manifest Permissions**:
   - Wake lock: Managed automatically by iOS (no explicit permission)
   - Full screen: No equivalent (iOS handles wake notifications differently)

### Permission Grouping Strategy

**Decision**: Group permissions by request mechanism:

```dart
enum PermissionType {
  runtime,          // Request via permission_handler
  specialSettings,  // Navigate to specific settings screen
  manifestOnly,     // No runtime request needed (check granted status only)
}
```

**Permission Configuration**:
```dart
const alarmPermissionSteps = [
  PermissionStep(
    key: 'notification',
    title: 'Notifications',
    description: 'Allow WillUp to trigger alarms even when the app is closed.',
    type: PermissionType.runtime,
  ),
  PermissionStep(
    key: 'exactAlarm',
    title: 'Exact alarm scheduling',
    description: 'Ensure alarms ring at precisely the scheduled time.',
    type: PermissionType.specialSettings, // Android-specific
  ),
  PermissionStep(
    key: 'camera',
    title: 'Camera access',
    description: 'Required for mirror selfie mission to verify you're awake.',
    type: PermissionType.runtime,
  ),
  PermissionStep(
    key: 'microphone',
    title: 'Microphone access',
    description: 'Required for voice affirmation mission to confirm you're alert.',
    type: PermissionType.runtime,
  ),
  // WAKE_LOCK, USE_FULL_SCREEN_INTENT, VIBRATE, DISABLE_KEYGUARD are manifestOnly
  // Not shown in permission wizard (auto-granted on Android, N/A on iOS)
];
```

**Platform Abstraction in PermissionManager**:
```dart
abstract class IPermissionManager {
  Future<PermissionSnapshot> checkPermissions(List<String> keys);
  Future<PermissionSnapshot> requestPermissions(List<String> keys);
}

class PermissionManager implements IPermissionManager {
  @override
  Future<PermissionSnapshot> requestPermissions(List<String> keys) async {
    for (final key in keys) {
      final step = _findStepByKey(key);
      switch (step.type) {
        case PermissionType.runtime:
          await _requestRuntimePermission(key);
          break;
        case PermissionType.specialSettings:
          await _openSpecialSettings(key);
          break;
        case PermissionType.manifestOnly:
          // No action needed, just check status
          break;
      }
    }
    return checkPermissions(keys);
  }
}
```

**Decision**: Abstract platform-specific permission request flows behind `PermissionManager` service. Use `PermissionType` enum in `PermissionStep` model to determine request mechanism. Manifest-only permissions are not displayed in wizard UI.

**Alternatives Considered**:
- **Expose platform differences in UI**: Rejected to keep UI code clean
- **Separate Android/iOS permission configurations**: Rejected; single config with type metadata is cleaner
- **Request all permissions via settings navigation**: Rejected; runtime dialogs provide better UX when available

**Rationale**: Platform differences are inevitable. Service layer abstraction keeps UI code platform-agnostic while handling platform-specific request mechanisms correctly. PermissionType metadata makes permission behavior explicit and testable.

**References**:
- Android Permissions: https://developer.android.com/guide/topics/permissions/overview
- Android 12+ Exact Alarms: https://developer.android.com/about/versions/12/behavior-changes-12#exact-alarm-permission
- iOS Permission Best Practices: https://developer.apple.com/documentation/uikit/protecting_the_user_s_privacy
- permission_handler package: https://pub.dev/packages/permission_handler

---

## Summary

All research tasks completed with concrete decisions:

1. **Time Picker**: Replace `CupertinoTimerPicker` with `CupertinoDatePicker` (mode: time) for infinite scroll
2. **Permission Lifecycle**: Use `WidgetsBindingObserver` to detect app resume and refresh permissions
3. **Shared Components**: Extract generic `PermissionWizard` to `lib/shared/permissions/` with callback-based API
4. **Platform Permissions**: Use `PermissionType` enum and service layer to abstract platform-specific request mechanisms

**Next Steps**: Proceed to Phase 1 (Design & Contracts) to create data models, service contracts, and integration test scenarios based on these decisions.

**Status**: ✅ Complete
