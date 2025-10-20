# Data Model: Alarm Time Picker and Permission Setup Fixes

**Feature**: 004-alarm-small-fixes
**Date**: 2025-10-20
**Status**: Design Phase

## Overview

This document defines the data entities for the shared permission system and alarm-specific permission configuration. The design emphasizes reusability across features (alarms, modes, future onboarding) while maintaining type safety and clarity.

---

## Entity: PermissionStep

**Location**: `lib/shared/permissions/models/permission_step.dart`

**Purpose**: Represents a single permission requirement with metadata for display and request handling.

**Fields**:

| Field | Type | Required | Description | Constraints |
|-------|------|----------|-------------|-------------|
| `key` | `String` | Yes | Unique identifier for this permission (e.g., 'notification', 'camera') | Must be unique within a permission set |
| `title` | `String` | Yes | User-facing display title | Non-empty |
| `description` | `String` | Yes | Explanation of why this permission is needed | Non-empty |
| `type` | `PermissionType` | Yes | How to request this permission | Enum value |

**Enum: PermissionType**:
```dart
enum PermissionType {
  runtime,          // Request via permission_handler package
  specialSettings,  // Navigate to specific settings screen (e.g., SCHEDULE_EXACT_ALARM)
  manifestOnly,     // No runtime request (auto-granted via AndroidManifest.xml)
}
```

**Validation Rules**:
- `key` must be non-empty and unique within the list of permission steps
- `title` and `description` must be non-empty strings
- `type` determines request behavior in `PermissionManager`

**Example**:
```dart
const PermissionStep(
  key: 'notification',
  title: 'Notifications',
  description: 'Allow WillUp to trigger alarms even when the app is closed.',
  type: PermissionType.runtime,
);
```

**Relationships**:
- Used by: `PermissionWizard` widget (display UI)
- Used by: `PermissionManager` service (determine request mechanism)
- Configuration: `alarmPermissionSteps`, `appBlockerPermissionSteps`

---

## Entity: PermissionSnapshot

**Location**: `lib/shared/permissions/models/permission_snapshot.dart`

**Purpose**: Immutable snapshot of current permission grant states for a set of permission keys.

**Fields**:

| Field | Type | Required | Description | Constraints |
|-------|------|----------|-------------|-------------|
| `granted` | `Map<String, bool>` | Yes | Map of permission key to granted status | All keys from permission steps must be present |

**Computed Properties**:

| Property | Type | Description | Implementation |
|----------|------|-------------|----------------|
| `allGranted` | `bool` | Whether all permissions are granted | `!granted.values.contains(false)` |
| `missingKeys` | `List<String>` | List of keys for permissions not yet granted | `granted.entries.where((e) => !e.value).map((e) => e.key).toList()` |

**Validation Rules**:
- `granted` map must contain an entry for every permission key in the associated permission steps
- Boolean values represent current grant state (true = granted, false = denied/not requested)

**Example**:
```dart
PermissionSnapshot(
  granted: {
    'notification': true,
    'exactAlarm': false,
    'camera': true,
    'microphone': false,
  },
);

// Usage
if (snapshot.allGranted) {
  // Bypass permission screen
} else {
  // Show permission wizard for snapshot.missingKeys
}
```

**Relationships**:
- Created by: `PermissionManager.checkPermissions()`
- Updated by: `PermissionManager.requestPermissions()`
- Consumed by: `PermissionWizard` (display granted/pending state)

---

## Configuration: Alarm Permission Steps

**Location**: `lib/features/alarm/models/alarm_permission_steps.dart`

**Purpose**: Defines the specific permissions required for alarm functionality.

**Definition**:
```dart
import 'package:willup/shared/permissions/models/permission_step.dart';

const List<PermissionStep> alarmPermissionSteps = [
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
    type: PermissionType.specialSettings, // Android 12+ special permission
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
];
```

**Notes**:
- Manifest-only permissions (WAKE_LOCK, USE_FULL_SCREEN_INTENT, VIBRATE, DISABLE_KEYGUARD) are not included because they don't require runtime requests
- `exactAlarm` is Android-specific; on iOS, this permission is not applicable (will be handled by `PermissionManager`)

**Relationships**:
- Used by: `AlarmPermissionsService` (check/request alarm permissions)
- Used by: Alarm permission wizard screens

---

## State Transitions

### Permission Flow State Machine

```
┌─────────────────┐
│ Not Checked     │  Initial state when app starts
└────────┬────────┘
         │ User navigates to alarms page
         ▼
┌─────────────────┐
│ Checking        │  AlarmPermissionsService.getPermissionSnapshot()
└────────┬────────┘
         │
    ┌────┴────┐
    │         │
    ▼         ▼
┌───────────────┐     ┌──────────────────┐
│ All Granted   │     │ Some Missing     │
└───────┬───────┘     └────────┬─────────┘
        │                      │
        │                      ▼
        │             ┌──────────────────┐
        │             │ Show Permission  │
        │             │ Wizard           │
        │             └────────┬─────────┘
        │                      │
        │                 ┌────┴────┐
        │                 │         │
        │                 ▼         ▼
        │          ┌─────────────┐  ┌────────────┐
        │          │ Requesting  │  │  Skipped   │
        │          └──────┬──────┘  └─────┬──────┘
        │                 │                │
        │    (App resumes from settings)   │
        │                 │                │
        │                 ▼                │
        │          ┌─────────────┐         │
        │          │ Re-checking │         │
        │          └──────┬──────┘         │
        │                 │                │
        │            ┌────┴────┐           │
        │            │         │           │
        │            ▼         ▼           │
        │    ┌──────────┐  ┌──────────┐   │
        │    │ Granted  │  │ Denied   │   │
        │    └────┬─────┘  └────┬─────┘   │
        │         │             │          │
        │         └──────┬──────┘          │
        │                ▼                 │
        └──────────▶ ┌──────────────┐ ◀───┘
                    │ Alarms Page   │
                    │ (if skipped)  │
                    └───────────────┘
                           │
            User taps "Create Alarm"
                           │
                           ▼
                    ┌──────────────┐
                    │ Check Perms  │
                    │ Again        │
                    └──────┬───────┘
                           │
                      ┌────┴────┐
                      │         │
                      ▼         ▼
                ┌──────────┐  ┌──────────────┐
                │ Granted  │  │ Show Wizard  │
                │ → Create │  │ Again        │
                └──────────┘  └──────────────┘
```

### Permission Wizard Interaction States

```
┌─────────────────┐
│ Wizard Opened   │  Initial display
└────────┬────────┘
         │
         ▼
┌─────────────────────────────┐
│ Display Steps with Status:  │
│ - Granted (✓ checkmark)     │
│ - Current (◉ active)        │
│ - Pending (○ inactive)      │
└─────────┬───────────────────┘
          │
     User taps "Grant"
          │
          ▼
┌───────────────────────┐
│ Navigate to Settings  │  permission_handler.request() or custom intent
└───────┬───────────────┘
        │
   App paused
        │
        ▼
┌───────────────────────┐
│ User in Settings      │  Grants/denies permission
└───────┬───────────────┘
        │
  App resumed
        │
        ▼
┌───────────────────────┐
│ Refresh Snapshot      │  didChangeAppLifecycleState → checkPermissions()
└───────┬───────────────┘
        │
    ┌───┴────┐
    │        │
    ▼        ▼
┌────────┐  ┌─────────┐
│Granted │  │ Denied  │
└───┬────┘  └────┬────┘
    │            │
    │  Update UI │
    │            │
    └─────┬──────┘
          │
          ▼
┌───────────────────────┐
│ Move to Next Step     │  _currentIndex++
└───────┬───────────────┘
        │
    All granted?
        │
   ┌────┴────┐
   │         │
   ▼         ▼
┌────────┐  ┌──────────┐
│  Yes   │  │    No    │
│  →Done │  │→Continue │
└────────┘  └──────────┘
```

---

## Validation Rules Summary

| Entity | Validation | Enforcement Point |
|--------|-----------|-------------------|
| `PermissionStep.key` | Must be unique within permission steps list | Build-time (const definition) |
| `PermissionStep.title` | Non-empty | Compile-time (required field) |
| `PermissionStep.description` | Non-empty | Compile-time (required field) |
| `PermissionSnapshot.granted` | Must contain all permission step keys | Runtime (service layer) |
| `PermissionSnapshot` | Immutable after creation | Compile-time (freezed class) |
| Permission state refresh | Must occur on app lifecycle resume | Runtime (WidgetsBindingObserver) |

---

## Design Principles Applied

1. **Immutability**: `PermissionSnapshot` is immutable (freezed class); state changes create new instances
2. **Separation of Concerns**: Permission configuration (steps) separated from runtime state (snapshot)
3. **Type Safety**: Enums for permission types prevent invalid request mechanisms
4. **Reusability**: Shared models support alarms, modes, and future onboarding without modification
5. **Platform Abstraction**: `PermissionType` enum abstracts platform-specific request differences

---

## Migration Path for Modes Feature

**Current**: Modes uses `AppBlockerPermissionStep` (feature-specific model)

**After**: Modes uses shared `PermissionStep` model with app-blocker configuration

**Changes**:
```dart
// Before (modes-specific):
class AppBlockerPermissionStep {
  final String key;
  final String title;
  final String description;
  final bool optional;  // ← Removed in shared model
}

// After (shared model):
const List<PermissionStep> appBlockerPermissionSteps = [
  PermissionStep(
    key: 'usage',
    title: 'Usage access',
    description: 'Allow WillUp to detect which apps are active so it can block distractions.',
    type: PermissionType.specialSettings,
  ),
  PermissionStep(
    key: 'notification',
    title: 'Notification listener',
    description: 'Enable notification access so WillUp can detect browser navigation and system events.',
    type: PermissionType.specialSettings,
  ),
  PermissionStep(
    key: 'accessibility',
    title: 'Accessibility service',
    description: 'Turn on the accessibility service so WillUp can intercept launches, including split-screen and pop-up windows.',
    type: PermissionType.specialSettings,
  ),
];
```

**Note**: The `optional` field from the original model is removed because all alarm permissions are mandatory per clarified requirements (spec.md Session 2025-10-20).

---

## Status

✅ **Complete**: All entities, validation rules, and state transitions defined.

**Next Step**: Create service contracts in `contracts/` directory.
