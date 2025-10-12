# Data Model: Alarms List and Complete Alarm Configuration

**Feature Branch**: `002-i-would-like`
**Date**: 2025-10-12

## Overview
Domain-Driven Design (DDD) approach with Alarm as aggregate root, value objects for configuration, and runtime state tracking via AlarmInstance. All models are immutable (freezed) with JSON serialization support.

## Core Entities

### 1. Alarm (Aggregate Root)
**Purpose**: Persistent alarm schedule and configuration

**File**: `lib/features/alarm/models/alarm.dart`

```dart
@freezed
class Alarm with _$Alarm {
  const factory Alarm({
    required String id,                      // UUID
    required String label,                   // User-defined alarm name
    required TimeLocal timeLocal,            // {hour, minute} local time
    required String timezone,                // IANA string (e.g., "Australia/Melbourne")
    required RecurrenceRule recurrence,      // One-time or weekly pattern
    required bool enabled,                   // Active/inactive state
    required SnoozeConfig snooze,            // {enabled, interval, maxCount}
    required VolumeRamp volumeRamp,          // {enabled, startVolume, maxVolume, duration}
    required VibrationConfig vibration,      // {enabled, patternMs[], intensity}
    required AlarmSound sound,               // System/asset/file union
    required List<MissionRequirement> missions, // Max 3 missions
    DateTime? nextTriggerAtLocal,            // Next scheduled time (indexed)
    DateTime? lastTriggerAtLocal,            // Last fire time
    @Default(1) int schemaVersion,           // Versioning for migrations
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,                     // Soft delete support
  }) = _Alarm;

  factory Alarm.fromJson(Map<String, dynamic> json) => _$AlarmFromJson(json);
}
```

**Validation Rules** (enforced at construction):
- `missions.length <= 3` (max 3 missions per alarm)
- `timeLocal.hour >= 0 && timeLocal.hour < 24`
- `timeLocal.minute >= 0 && timeLocal.minute < 60`
- `volumeRamp.startVolume <= volumeRamp.maxVolume`
- `enabled == false` implies `nextTriggerAtLocal == null`
- `timezone` must be valid IANA string

**State Transitions**:
- enabled: `false → true` triggers next trigger calculation
- enabled: `true → false` clears next trigger
- Configuration change while enabled: recompute next trigger

### 2. AlarmInstance (Runtime State)
**Purpose**: Tracks each individual alarm firing (ephemeral, not persisted)

**File**: `lib/features/alarm/models/alarm_instance.dart`

```dart
@freezed
class AlarmInstance with _$AlarmInstance {
  const factory AlarmInstance({
    required String instanceId,              // UUID for this firing
    required String alarmId,                 // FK to Alarm
    required DateTime scheduledAt,           // When it should fire
    DateTime? firedAt,                       // When it actually fired
    required AlarmState state,               // Current execution state
    DateTime? snoozedUntil,                  // If snoozed, until when
    @Default([]) List<MissionProgress> missionProgress, // Real-time mission tracking
    String? dismissalReason,                 // Why dismissed (success/timeout/manual)
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _AlarmInstance;

  factory AlarmInstance.fromJson(Map<String, dynamic> json) => _$AlarmInstanceFromJson(json);
}

enum AlarmState {
  scheduled,        // Pending execution
  ringing,          // Currently ringing
  pausedForMission, // User clicked "Start Mission", audio paused
  snoozed,          // User snoozed
  dismissed,        // Successfully completed
  expired,          // Timeout/failure
}
```

**State Flow**:
```
scheduled → ringing → pausedForMission → {
  timeout → ringing (if no mission activity in 30s)
  success → dismissed (mission complete)
}
ringing → snoozed → ringing (after snooze duration)
```

## Value Objects

### 3. TimeLocal
**Purpose**: Hour + minute representation for local time

```dart
@freezed
class TimeLocal with _$TimeLocal {
  const factory TimeLocal({
    required int hour,    // 0-23
    required int minute,  // 0-59
  }) = _TimeLocal;

  factory TimeLocal.fromJson(Map<String, dynamic> json) => _$TimeLocalFromJson(json);

  // Helper: hour24 for calculations
  int get hour24 => hour;

  // Helper: format for display (uses device system settings)
  String format() {
    // Implementation delegates to intl or device format
  }
}
```

### 4. RecurrenceRule (Discriminated Union)
**Purpose**: Defines one-time vs. weekly recurring patterns

```dart
@freezed
class RecurrenceRule with _$RecurrenceRule {
  const factory RecurrenceRule.oneTime({
    required DateTime dateLocal,  // Specific date for one-time alarm
  }) = OneTimeRecurrence;

  const factory RecurrenceRule.weekly({
    required Set<int> days,       // 0=Sun, 1=Mon, ..., 6=Sat
  }) = WeeklyRecurrence;

  factory RecurrenceRule.fromJson(Map<String, dynamic> json) => _$RecurrenceRuleFromJson(json);
}

// Weekday constants
enum Weekday {
  sunday(0),
  monday(1),
  tuesday(2),
  wednesday(3),
  thursday(4),
  friday(5),
  saturday(6);

  final int value;
  const Weekday(this.value);
}
```

**Example JSON**:
```json
{
  "runtimeType": "weekly",
  "days": [1, 3, 5]  // Monday, Wednesday, Friday
}
```

### 5. SnoozeConfig
**Purpose**: Snooze behavior configuration

```dart
@freezed
class SnoozeConfig with _$SnoozeConfig {
  const factory SnoozeConfig({
    required bool enabled,
    @Default(5) int intervalMinutes,   // Minutes between snoozes (1, 5, 10, 15, 30)
    @Default(3) int maxCount,          // Max snoozes allowed (1-5)
  }) = _SnoozeConfig;

  factory SnoozeConfig.fromJson(Map<String, dynamic> json) => _$SnoozeConfigFromJson(json);
}
```

**Validation**:
- `maxCount >= 1 && maxCount <= 5`
- `intervalMinutes > 0`

### 6. VolumeRamp
**Purpose**: Gradual volume increase ("Extra Load" feature)

```dart
@freezed
class VolumeRamp with _$VolumeRamp {
  const factory VolumeRamp({
    required bool enabled,
    @Default(0.2) double startVolume,   // 0.0-1.0
    @Default(1.0) double maxVolume,     // 0.0-1.0
    @Default(30) int durationSeconds,   // Ramp duration
  }) = _VolumeRamp;

  factory VolumeRamp.fromJson(Map<String, dynamic> json) => _$VolumeRampFromJson(json);
}
```

**Validation**:
- `startVolume <= maxVolume`
- `startVolume >= 0 && startVolume <= 1`
- `maxVolume >= 0 && maxVolume <= 1`

### 7. VibrationConfig
**Purpose**: Vibration pattern configuration

```dart
@freezed
class VibrationConfig with _$VibrationConfig {
  const factory VibrationConfig({
    required bool enabled,
    @Default([600, 300]) List<int> patternMs,  // Vibration pattern (on/off in ms)
    @Default(1.0) double intensity,             // 0.0-1.0
  }) = _VibrationConfig;

  factory VibrationConfig.fromJson(Map<String, dynamic> json) => _$VibrationConfigFromJson(json);
}
```

**Note**: For MVP, use system default pattern (simple boolean), detailed config for future.

### 8. AlarmSound (Discriminated Union)
**Purpose**: Sound source selection (system/asset/file)

```dart
@freezed
class AlarmSound with _$AlarmSound {
  const factory AlarmSound.systemRingtone({
    required String ringtoneId,  // Platform-specific ringtone identifier
    @Default(true) bool loop,
  }) = SystemRingtone;

  const factory AlarmSound.appAsset({
    required String assetPath,   // Asset path in app bundle
    @Default(true) bool loop,
  }) = AppAsset;

  const factory AlarmSound.fileUri({
    required String uri,         // Local file URI from user's device
    @Default(true) bool loop,
  }) = FileUri;

  factory AlarmSound.fromJson(Map<String, dynamic> json) => _$AlarmSoundFromJson(json);
}
```

**Example JSON**:
```json
{
  "runtimeType": "systemRingtone",
  "ringtoneId": "ringtone_default",
  "loop": true
}
```

**Default**: If user doesn't select, use `AlarmSound.systemRingtone(ringtoneId: 'default', loop: true)`

### 9. MissionRequirement (Discriminated Union)
**Purpose**: Mission configuration for alarm dismissal

```dart
@freezed
class MissionRequirement with _$MissionRequirement {
  const factory MissionRequirement.selfie({
    @Default(true) bool requireMirror,         // Must be mirror selfie
    @Default(0.7) double successThreshold,     // AI validation threshold (stubbed)
    @Default(30) int inactivityTimeoutSeconds, // 30s timeout
  }) = SelfieMission;

  const factory MissionRequirement.voice({
    @Default(0.7) double similarityThreshold,  // Speech-to-text match threshold
    @Default(30) int inactivityTimeoutSeconds,
    @Default('en') String locale,              // Language code
    @Default([]) List<String> candidateSentences, // Pool of sentences
  }) = VoiceMission;

  const factory MissionRequirement.shake({
    @Default(50) int targetCount,              // Number of shakes required
    @Default(30) int inactivityTimeoutSeconds,
    @Default(2.5) double sensitivity,          // Shake detection sensitivity
  }) = ShakeMission;

  factory MissionRequirement.fromJson(Map<String, dynamic> json) => _$MissionRequirementFromJson(json);
}
```

**Example JSON**:
```json
{
  "runtimeType": "shake",
  "targetCount": 50,
  "inactivityTimeoutSeconds": 30,
  "sensitivity": 2.5
}
```

### 10. MissionProgress (Runtime Discriminated Union)
**Purpose**: Real-time mission execution tracking (ephemeral, part of AlarmInstance)

```dart
@freezed
class MissionProgress with _$MissionProgress {
  const factory MissionProgress.selfie({
    required bool started,
    required bool completed,
    DateTime? startedAt,
    DateTime? completedAt,
    String? failureReason,
  }) = SelfieProgress;

  const factory MissionProgress.voice({
    required bool started,
    required bool completed,
    DateTime? startedAt,
    DateTime? completedAt,
    double? lastSimilarity,
    String? recordedText,
  }) = VoiceProgress;

  const factory MissionProgress.shake({
    required bool started,
    required bool completed,
    DateTime? startedAt,
    DateTime? completedAt,
    @Default(0) int currentCount,
  }) = ShakeProgress;

  factory MissionProgress.fromJson(Map<String, dynamic> json) => _$MissionProgressFromJson(json);
}
```

## Relationships

```
Alarm (1) → (0..3) MissionRequirement
  ↓
AlarmInstance (runtime, ephemeral)
  ↓
(0..3) MissionProgress (tracks mission execution)
```

**Cardinality Rules**:
- 1 Alarm has 0-3 MissionRequirements (max 3 enforced)
- 1 Alarm can have 0-N AlarmInstances (one per firing, ephemeral)
- 1 AlarmInstance has exactly N MissionProgress (matching mission count)

## Persistence Strategy

### Storage
- **Backend**: Hive (local NoSQL box)
- **Format**: JSON serialization via json_serializable
- **Box Name**: `alarms` (stores `List<Alarm>` as JSON strings)

### Indexing
- **Primary Index**: `nextTriggerAtLocal` (for efficient alarm scheduling queries)
- **Secondary Index**: `enabled` (filter active alarms)

### Repository Pattern
```dart
class AlarmRepository {
  static final AlarmRepository instance = AlarmRepository._();

  late Box<String> _box;
  final ValueNotifier<List<Alarm>> alarms = ValueNotifier([]);

  Future<void> init() async {
    _box = await Hive.openBox<String>('alarms');
    _loadAlarms();
  }

  Future<void> upsert(Alarm alarm) async {
    final json = alarm.toJson();
    await _box.put(alarm.id, jsonEncode(json));
    _loadAlarms();
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
    _loadAlarms();
  }

  Future<List<Alarm>> getAll() async {
    return alarms.value;
  }

  void _loadAlarms() {
    final list = _box.values
        .map((json) => Alarm.fromJson(jsonDecode(json)))
        .toList();
    list.sort((a, b) => (a.nextTriggerAtLocal ?? DateTime(0))
        .compareTo(b.nextTriggerAtLocal ?? DateTime(0)));
    alarms.value = list;
  }
}
```

### Next Trigger Calculation
**Service**: `NextTriggerCalculator`

**Logic**:
1. If alarm disabled → return null
2. If one-time recurrence → return dateLocal + timeLocal
3. If weekly recurrence → find next occurrence in selected days
4. Handle timezone conversion (IANA → local → UTC)
5. **Ensures single alarm instance** for multi-day alarms (calculates next firing only)

**Example**:
```dart
// Alarm: Mon/Wed/Fri at 6:30 AM
// Current: Tuesday 8:00 AM
// Next trigger: Wednesday 6:30 AM (single instance, not 3)
```

## Validation Rules Summary

1. **Alarm**:
   - Max 3 missions
   - Valid time (0-23h, 0-59m)
   - startVolume ≤ maxVolume
   - enabled=false → no next trigger

2. **RecurrenceRule**:
   - Weekly: days stored as Set<int> (0-6)
   - One-time: specific DateTime

3. **SnoozeConfig**:
   - maxCount: 1-5
   - intervalMinutes > 0

4. **VolumeRamp**:
   - startVolume ≤ maxVolume
   - Both in range [0.0, 1.0]

5. **MissionRequirement**:
   - Thresholds in range [0.0, 1.0]
   - Timeout ≥ 1 second

## State Machine: Alarm Lifecycle

```
[Created/Edited]
    ↓
[enabled = true]
    ↓
[Calculate next trigger] ← recompute on config change
    ↓
[Schedule with flutter_local_notifications]
    ↓
[Alarm fires at scheduled time]
    ↓
[Create AlarmInstance(state: ringing)]
    ↓
[User clicks "Start Mission"]
    ↓
[AlarmInstance(state: pausedForMission)]
    ↓
  ┌─────────────────┐
  │ Mission timeout │ → [state: ringing] (resume alarm)
  │  (no activity)  │
  └─────────────────┘
    ↓
[Mission success]
    ↓
[AlarmInstance(state: dismissed)]
    ↓
[Recompute next trigger for recurring alarms]
```

## Example JSON: Complete Alarm

```json
{
  "id": "01J9YH8S6M1R3V...",
  "label": "Gym Workout",
  "timeLocal": {
    "hour": 6,
    "minute": 30
  },
  "timezone": "Australia/Melbourne",
  "recurrence": {
    "runtimeType": "weekly",
    "days": [1, 3, 5]
  },
  "enabled": true,
  "snooze": {
    "enabled": true,
    "intervalMinutes": 5,
    "maxCount": 2
  },
  "volumeRamp": {
    "enabled": true,
    "startVolume": 0.2,
    "maxVolume": 1.0,
    "durationSeconds": 30
  },
  "vibration": {
    "enabled": true,
    "patternMs": [600, 300],
    "intensity": 1.0
  },
  "sound": {
    "runtimeType": "systemRingtone",
    "ringtoneId": "ringtone_default",
    "loop": true
  },
  "missions": [
    {
      "runtimeType": "shake",
      "targetCount": 50,
      "inactivityTimeoutSeconds": 30,
      "sensitivity": 2.5
    },
    {
      "runtimeType": "voice",
      "similarityThreshold": 0.7,
      "inactivityTimeoutSeconds": 30,
      "locale": "en",
      "candidateSentences": []
    }
  ],
  "nextTriggerAtLocal": "2025-10-13T06:30:00",
  "lastTriggerAtLocal": null,
  "schemaVersion": 1,
  "createdAt": "2025-10-11T16:09:00",
  "updatedAt": "2025-10-11T16:09:00",
  "deletedAt": null
}
```

---
*Data model designed: 2025-10-12*
*Follows DDD principles with immutable models and clear aggregate boundaries*
