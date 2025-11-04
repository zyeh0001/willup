# Data Model: Alarm Missions (Phase 1)

**Date**: 2025-10-22
**Feature**: Mission-based alarm dismissal with photo missions
**Status**: Complete

---

## Entity Relationship Overview

```
┌─────────────┐       0..1      ┌─────────────────────┐
│   Alarm     │◆───────────────▷│ MissionConfiguration│
│             │                 │                     │
│ - id        │                 │ - missionType       │
│ - time      │                 │ - configOptions     │
│ - days[]    │                 └─────────────────────┘
│ - mission?  │                           │
└─────────────┘                           │ references
                                          │
                                          ▽
                            ┌──────────────────────────┐
                            │      Mission (Type)      │
                            │                          │
                            │ - id                     │
                            │ - name                   │
                            │ - description            │
                            │ - icon                   │
                            │ - configOptions[]        │
                            │ + validate()             │
                            └──────────────────────────┘
                                          △
                                          │ implements
                                          │
                            ┌──────────────────────────┐
                            │    PhotoMission          │
                            │                          │
                            │ + validate() → stubbed   │
                            │ + buildExecutionScreen() │
                            └──────────────────────────┘

Runtime Execution:
┌─────────────────────┐
│  MissionProgress    │
│                     │
│ - alarmId           │
│ - startTime         │
│ - remainingSeconds  │
│ - state enum        │
│ - attempts[]        │
└─────────────────────┘
```

---

## 1. Mission (Abstract Interface)

**Purpose**: Defines mission type behavior (Strategy Pattern from research.md)

**Attributes**:
| Field | Type | Description | Source |
|-------|------|-------------|--------|
| `id` | String | Unique mission type identifier (e.g., "photo_mirror") | FR-003 |
| `name` | String | Display name (e.g., "Take a Photo in Front of a Mirror") | FR-002 |
| `description` | String | Short description shown on card | FR-002 |
| `icon` | IconData | Mission icon for grid card | FR-002 |
| `configOptions` | List\<MissionConfigOption\> | Available configuration choices | FR-007 |

**Methods**:
| Method | Returns | Description | Source |
|--------|---------|-------------|--------|
| `validate(MissionAttempt)` | Future\<MissionResult\> | Validates mission completion (stubbed Phase 1) | FR-039 |
| `buildExecutionScreen()` | Widget | Builds mission-specific UI | FR-025 |
| `isInteraction(MissionInteraction)` | bool | Checks if action resets idle timer | FR-028 |

**Validation Rules**:
- `id` must be unique across all mission types
- `name` and `description` required for UI display
- `configOptions` can be empty (no configuration needed)

**State Transitions**: N/A (stateless definition)

**Relationships**:
- Referenced by `MissionConfiguration` (many-to-one)
- Implemented by concrete mission types (`PhotoMission`, future: `VoiceMission`, `ShakeMission`)

---

## 2. PhotoMission (Concrete Implementation)

**Purpose**: Phase 1 mirror photo mission implementation

**Attributes** (inherits from Mission):
| Field | Value | Description |
|-------|-------|-------------|
| `id` | "photo_mirror" | Hardcoded mission type ID |
| `name` | "Take a Photo in Front of a Mirror" | Display name |
| `description` | "Capture your reflection to prove you're up" | Card description |
| `icon` | Icons.camera_alt | Material camera icon |
| `configOptions` | [SelfieOption, MirrorOption] | Two photo types |

**Configuration Options**:
```dart
enum PhotoType {
  selfie,  // "Take a selfie yourself"
  mirror   // "Take a photo in front of a mirror"
}
```

**Methods**:
- `validate(MissionAttempt)`: Phase 1 always returns success (FR-039), future: AI mirror detection (FR-040)
- `buildExecutionScreen()`: Returns `PhotoMissionExecutionScreen` widget with camera UI
- `isInteraction(MissionInteraction)`: Returns true for camera capture, preview, retake actions (FR-028 clarification)

**Validation Rules**:
- Phase 1: Any photo captured = success (no validation)
- Storage full → success with warning message (FR-042)

**State Transitions**: N/A (mission type definition, not runtime state)

---

## 3. MissionConfiguration

**Purpose**: User-selected mission settings attached to an alarm

**Attributes**:
| Field | Type | Optional | Description | Source |
|-------|------|----------|-------------|--------|
| `missionType` | String | No | Mission type ID (e.g., "photo_mirror") | FR-011 |
| `configValues` | Map\<String, dynamic\> | No | Selected config options (e.g., {"photoType": "mirror"}) | FR-007 |
| `createdAt` | DateTime | No | Timestamp when mission added to alarm | - |

**Validation Rules**:
- `missionType` must reference existing `Mission.id`
- `configValues` keys must match mission's `configOptions`
- Cannot be empty map (at least one config value required)

**State Transitions**: N/A (stored configuration)

**Relationships**:
- Belongs to one `Alarm` (one-to-one) - FR-011
- References one `Mission` type by ID

**JSON Serialization** (via freezed + json_serializable):
```json
{
  "missionType": "photo_mirror",
  "configValues": {
    "photoType": "mirror"
  },
  "createdAt": "2025-10-22T14:30:00.000Z"
}
```

---

## 4. Alarm (Extended Entity)

**Purpose**: Existing alarm model extended with mission support

**NEW Attributes** (additions only):
| Field | Type | Optional | Description | Source |
|-------|------|----------|-------------|--------|
| `missionConfig` | MissionConfiguration? | Yes | Optional mission assignment | FR-011 |
| `dndOverride` | bool | No | Override DND mode (default: true) | FR-015 |

**Existing Attributes** (unchanged):
- `id`, `time`, `name`, `days[]`, `sound`, `vibration`, `snooze`, `extraLoad`

**Validation Rules**:
- `missionConfig` null allowed (alarms without missions valid) - FR-011
- Maximum 1 mission per alarm (FR-011 "zero or one")
- `dndOverride` defaults to true (clarification)

**State Transitions**: N/A (configuration entity)

**Relationships**:
- Has zero or one `MissionConfiguration` - FR-011
- Referenced by `MissionProgress` during runtime execution

---

## 5. MissionProgress (Runtime State)

**Purpose**: Tracks mission execution state including idle timer

**Attributes**:
| Field | Type | Optional | Description | Source |
|-------|------|----------|-------------|--------|
| `alarmId` | String | No | Associated alarm ID | - |
| `state` | MissionState enum | No | Current execution state | FR-027 |
| `startTime` | DateTime | No | Mission start timestamp | FR-027 |
| `remainingSeconds` | int | No | Idle timer countdown (0-30) | FR-027 |
| `lastInteractionTime` | DateTime | No | Last user interaction timestamp | FR-028 |
| `attempts` | List\<MissionAttempt\> | No | History of validation attempts | FR-041 |
| `persistedToStorage` | bool | No | Saved for force-close recovery | FR-022 |

**MissionState Enum**:
```dart
enum MissionState {
  idle,        // Not started
  executing,   // Camera/mission UI active, timer running
  paused,      // Timer paused (unused in Phase 1)
  timedOut,    // 30 seconds elapsed without interaction
  completed,   // Mission successfully validated
  failed       // Validation failed (unused Phase 1 - all succeed)
}
```

**Validation Rules**:
- `remainingSeconds` range: 0-30
- `state` must be `executing` when `remainingSeconds` > 0
- `attempts` list append-only (no removal)

**State Transitions**:
```
     idle
      │
      ↓ (user taps "Start Mission")
  executing (remainingSeconds = 30)
      │
      ├→ (mission interaction) → executing (reset to 30)
      ├→ (30s no interaction) → timedOut
      └→ (photo captured + validated) → completed

  timedOut → idle (user returns to alarm ringing page)
  completed → (navigate to success page, alarm stops)
```

**Relationships**:
- References one `Alarm` by ID
- References current `Mission` type by ID (from alarm's missionConfig)

**Persistence**:
- Saved to `shared_preferences` when `state` changes (FR-022 force-close resilience)
- Restored on app restart if state = executing/timedOut

**JSON Serialization**:
```json
{
  "alarmId": "alarm_123",
  "state": "executing",
  "startTime": "2025-10-22T07:00:00.000Z",
  "remainingSeconds": 22,
  "lastInteractionTime": "2025-10-22T07:00:08.000Z",
  "attempts": [],
  "persistedToStorage": true
}
```

---

## 6. MissionAttempt (Value Object)

**Purpose**: Records single mission validation attempt

**Attributes**:
| Field | Type | Optional | Description | Source |
|-------|------|----------|-------------|--------|
| `timestamp` | DateTime | No | When attempt occurred | FR-041 |
| `photoPath` | String? | Yes | File path if photo mission | FR-038 |
| `validationResult` | MissionResult | No | Success/failure + reason | FR-039 |

**Validation Rules**:
- `photoPath` required for photo missions
- `validationResult` never null

**State Transitions**: Immutable value object

**Relationships**: Owned by `MissionProgress`

---

## 7. MissionResult (Value Object)

**Purpose**: Validation outcome

**Attributes**:
| Field | Type | Optional | Description | Source |
|-------|------|----------|-------------|--------|
| `success` | bool | No | Mission completed successfully | FR-039 |
| `message` | String? | Yes | User-facing result message | FR-042 |
| `reason` | String? | Yes | Technical failure reason (logs) | - |

**Examples**:
- Success: `{success: true, message: null}`
- Storage full: `{success: true, message: "Storage full - photo not saved"}` (FR-042)
- Future failure: `{success: false, message: "Mirror not detected", reason: "vision_api_score_below_threshold"}`

---

## 8. MissionConfigOption (Value Object)

**Purpose**: Available configuration choice for a mission

**Attributes**:
| Field | Type | Description | Source |
|-------|------|-------------|--------|
| `key` | String | Config key (e.g., "photoType") | FR-007 |
| `label` | String | Display label (e.g., "Take a selfie yourself") | FR-007 |
| `value` | dynamic | Value to store (e.g., "selfie") | FR-007 |

**Validation Rules**:
- `key` unique within mission type
- `label` required for UI display

**Example**:
```dart
MissionConfigOption(
  key: "photoType",
  label: "Take a photo in front of a mirror",
  value: "mirror",
)
```

---

## 9. MissionInteraction (Enum)

**Purpose**: Types of user interactions that can reset idle timer

**Values**:
| Value | Description | Mission Types | Source |
|-------|-------------|---------------|--------|
| `cameraCapture` | Photo taken | Photo | FR-028 clarification |
| `cameraPreview` | Camera view activated | Photo | FR-028 clarification |
| `cameraRetake` | Retake button tapped | Photo | FR-028 clarification, FR-041 |
| `voiceRecord` | Record button tapped | Voice (future) | FR-028 clarification |
| `voiceReplay` | Replay button tapped | Voice (future) | FR-028 clarification |
| `shake` | Shake detection | Shake (future) | FR-028 clarification |

**Usage**: Passed to `Mission.isInteraction()` to determine if idle timer should reset

---

## 10. SuccessPage (UI State - Transient)

**Purpose**: Represents completion screen after mission success

**Attributes** (UI-only, not persisted):
| Field | Type | Description | Source |
|-------|------|-------------|--------|
| `alarmId` | String | Which alarm was completed | FR-033 |
| `missionName` | String | Display mission name in success message | FR-033 |
| `completionTime` | DateTime | When mission completed | FR-033 |

**Validation Rules**: N/A (ephemeral UI state)

**State Transitions**:
- Created when `MissionProgress.state` → completed
- Dismissed when user taps exit → return to normal app state (FR-034)

**Relationships**: References `Alarm` by ID for display purposes only

---

## Data Persistence Strategy

### Entities Persisted to shared_preferences:
1. **Alarm** (including `missionConfig` field) - stored as JSON
2. **MissionProgress** - stored during execution for force-close recovery (FR-022)

### Entities NOT Persisted (transient/derived):
3. **Mission** definitions - hardcoded in app (Phase 1: only PhotoMission)
4. **MissionAttempt** - stored in memory during execution, discarded after alarm dismissal
5. **SuccessPage state** - UI-only, not persisted

### Storage Keys:
```dart
// shared_preferences keys
static const String ALARMS_KEY = "alarms";
static const String MISSION_PROGRESS_KEY = "mission_progress_{alarmId}";
```

---

## Freezed Models Summary

All data models will use `freezed` for immutability + code generation:

```dart
@freezed
class MissionConfiguration with _$MissionConfiguration {
  factory MissionConfiguration({
    required String missionType,
    required Map<String, dynamic> configValues,
    required DateTime createdAt,
  }) = _MissionConfiguration;

  factory MissionConfiguration.fromJson(Map<String, dynamic> json) =>
      _$MissionConfigurationFromJson(json);
}

@freezed
class MissionProgress with _$MissionProgress {
  factory MissionProgress({
    required String alarmId,
    required MissionState state,
    required DateTime startTime,
    required int remainingSeconds,
    required DateTime lastInteractionTime,
    required List<MissionAttempt> attempts,
    @Default(false) bool persistedToStorage,
  }) = _MissionProgress;

  factory MissionProgress.fromJson(Map<String, dynamic> json) =>
      _$MissionProgressFromJson(json);
}
```

---

## Migration Path (Existing Alarm Model)

### Backward Compatibility:
- Existing alarms without `missionConfig` field → null (valid per FR-011)
- Existing alarms load normally, `missionConfig` optional field handled gracefully
- No data migration script needed (nullable field)

### Forward Compatibility:
- Future mission types (voice, shake) → add new concrete Mission implementations
- No changes to Alarm or MissionConfiguration structure required (extensible design per FR-004)

---

## Next Phase

**Phase 1 (continued)**: Generate navigation contracts, state provider interfaces, and quickstart scenarios based on data model above.
