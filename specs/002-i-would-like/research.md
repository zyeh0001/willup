# Research: Alarms List and Complete Alarm Configuration

**Feature Branch**: `002-i-would-like`
**Date**: 2025-10-12

## Overview
All technical decisions have been resolved through codebase analysis and user-provided implementation details. No unknowns remain - all context is clarified.

## Technical Decisions

### 1. Data Persistence Strategy
**Decision**: Use Hive for local storage with JSON serialization

**Rationale**:
- User specified "Hive/Drift" as storage options
- Hive is lightweight, fast, and already used in modes feature (ModesRepository pattern)
- JSON serialization via json_serializable ensures type safety
- Supports indexing on nextTriggerAtLocal for efficient alarm scheduling queries
- No network dependency (offline-first requirement)

**Alternatives Considered**:
- Drift (SQLite): More complex, overkill for simple key-value alarm storage
- shared_preferences: Too limited for complex nested objects and querying
- File-based JSON: No indexing, slower queries

**Implementation Pattern**: Follow ModesRepository structure from `lib/features/modes/data/modes_repository.dart`

### 2. State Management Architecture
**Decision**: Riverpod with feature-scoped providers

**Rationale**:
- Already used throughout the app (modes feature uses Riverpod)
- Aligns with Feature-First Architecture (Constitution Principle I)
- Supports reactive UI updates for alarm list
- Clean separation between global state (alarms list) and instance state (runtime)

**Alternatives Considered**:
- Provider: Less type-safe, more verbose
- Bloc: Overkill for CRUD operations
- Direct StatefulWidget: Doesn't scale for cross-screen state

**Implementation**:
- `alarmsProvider`: Global StateNotifier for alarm list (CRUD operations)
- `alarmRepositoryProvider`: Hive repository singleton
- `alarmInstanceProvider`: Runtime state tracking during alarm execution

### 3. Alarm Scheduling Architecture
**Decision**: Extend existing AlarmSchedulerService with recurring alarm support

**Rationale**:
- Service already exists at `lib/core/services/alarm_scheduler_service.dart`
- Uses flutter_local_notifications for background execution
- Platform-native implementation (AlarmManager on Android, UNNotificationCenter on iOS)
- Need to add: recurring pattern support, next trigger calculation, multi-day single instance

**Key Enhancement**: NextTriggerCalculator service
- Computes next alarm time based on RecurrenceRule (weekly/one-time)
- Handles timezone conversion (IANA timezone support)
- Ensures multi-day alarms create single alarm instance with proper recurrence logic

**Alternatives Considered**:
- Multiple alarm instances per day: Violates user requirement #4 (single instance for multi-day)
- Cron-based scheduling: Unnecessary complexity for simple weekly patterns
- Manual polling: Battery drain, unreliable

### 4. Time Picker UI Pattern
**Decision**: Use CupertinoTimerPicker with limited visible items (3 items: previous, current, next)

**Rationale**:
- User requirement #6: "only show on the UI of the time previous and next"
- Modes feature already uses CupertinoTimerPicker (mode_setting_screen.dart:130-136)
- Native iOS-style scrolling behavior familiar to users
- Can customize itemExtent and visibleItemCount for 3-item display

**Alternatives Considered**:
- Custom wheel picker: Reinventing the wheel, more maintenance
- Material TimePicker: Doesn't support limited visible items
- NumberPicker package: Extra dependency, similar to Cupertino

### 5. Modal Bottom Sheet Pattern
**Decision**: Follow modes feature modal pattern with showModalBottomSheet + showDragHandle

**Rationale**:
- Consistent with existing UI (modes_page.dart:289-325, mode_setting_screen.dart:110-150)
- User requirement #1: "follow current UI design principle... bottom up modal behavior"
- Provides native gesture handling (drag to dismiss)
- Supports keyboard avoidance for text input

**Implementation Examples**:
- Sound picker modal: List of system ringtones + local music option
- Snooze config modal: Snooze count (1-5) + duration picker
- All modals have "Save" button at bottom, close on save

### 6. Alarm Card Design Pattern
**Decision**: Card-based list following modes _ModeListTile pattern

**Rationale**:
- User requirement #1: "follow current UI design principle... card"
- Modes feature provides reference: Card + InkWell + rounded corners + padding (modes_page.dart:447-533)
- Shows preview info: time, name, days, toggle switch
- PopupMenuButton for delete action (top-right corner)

**Day Display Logic**:
- Single day: Full name (e.g., "SUN")
- Multiple days: M•T•W format with dots above selected days
- Reference: modes_page.dart:168-213 for day label patterns

### 7. Theming Strategy
**Decision**: Strict adherence to dark_theme.dart values, no hardcoded colors

**Rationale**:
- User requirement #2: "use the theme for UI designs as much as possible"
- Constitution Development Standards: "ALL widgets MUST strictly follow theme, hardcoded values FORBIDDEN"
- Existing theme provides: AppColors palette, text styles, card styling, button themes

**Key Theme Values to Use**:
- Surface: AppColors.surfaceA20 (cards, sheets)
- Primary: AppColors.primaryA10 (accents, buttons)
- Text: theme.textTheme.bodyMedium (grey descriptions per requirement #6)
- Borders: theme.inputDecorationTheme.border (rounded 12px)

### 8. Sound Selection Architecture
**Decision**: Use flutter_ringtone_player + file_picker for sound selection

**Rationale**:
- Need access to system default ringtones (OS-provided)
- Need local music file selection from user's device
- flutter_ringtone_player provides platform-native ringtone access
- file_picker allows audio file selection from storage

**Sound Model Design**:
```dart
// Discriminated union via freezed
sealed class AlarmSound {
  factory AlarmSound.systemRingtone({required String ringtoneId, bool loop}) = SystemRingtone;
  factory AlarmSound.appAsset({required String assetPath, bool loop}) = AppAsset;
  factory AlarmSound.fileUri({required String uri, bool loop}) = FileUri;
}
```

**Alternatives Considered**:
- assets_audio_player: Doesn't access system ringtones
- audioplayers: No built-in ringtone access
- Native platform channels: Overkill, packages provide this

### 9. Vibration Configuration
**Decision**: Simple boolean toggle with system default pattern

**Rationale**:
- User requirement #4: "no detail config for vibration"
- Use device's default alarm vibration pattern
- vibration package for platform-native vibration control

**Implementation**: Single `vibrationEnabled` boolean in Alarm model, no custom patterns for MVP

### 10. Snooze Configuration
**Decision**: Snooze count (1-5) + duration in minutes

**Rationale**:
- User clarification: "Snooze time = number of snoozes allowed (1-5), duration = minutes between each snooze"
- Store as value object: SnoozeConfig(enabled, maxCount, intervalMinutes)
- Track snooze count in AlarmInstance runtime state

**UI**: Bottom sheet modal with:
- Number picker for count (1-5)
- Duration picker for minutes (1, 5, 10, 15, 30 options)
- Save button

## Dependencies Analysis

### Required Packages
All packages analyzed for compatibility with Flutter 3.35.5 / Dart 3.9.2:

1. **freezed** + **freezed_annotation** (^2.4.0) - Immutable data classes
2. **json_annotation** (^4.8.0) + **json_serializable** (^6.7.0) - JSON serialization
3. **build_runner** (^2.4.0) - Code generation
4. **riverpod** + **flutter_riverpod** (^2.4.0) - State management
5. **hive** + **hive_flutter** (^2.3.0) - Local storage
6. **flutter_local_notifications** (^16.0.0) - Already in use, supports alarm scheduling
7. **timezone** (^0.9.0) - IANA timezone support
8. **flutter_ringtone_player** (^4.0.0) - System ringtone access
9. **file_picker** (^6.0.0) - Local audio file selection
10. **vibration** (^1.8.0) - Device vibration control

### Already Installed
- go_router (navigation)
- shared_preferences (settings)

## Best Practices

### Freezed Model Pattern
```dart
@freezed
class Alarm with _$Alarm {
  const factory Alarm({
    required String id,
    required String label,
    required TimeLocal timeLocal,
    required String timezone,
    required RecurrenceRule recurrence,
    required bool enabled,
    // ... other fields
    @Default(1) int schemaVersion,
  }) = _Alarm;

  factory Alarm.fromJson(Map<String, dynamic> json) => _$AlarmFromJson(json);
}
```

### Repository Pattern (from ModesRepository)
```dart
class AlarmRepository {
  static final AlarmRepository instance = AlarmRepository._();
  AlarmRepository._();

  late Box<String> _box;
  final ValueNotifier<List<Alarm>> alarms = ValueNotifier([]);

  Future<void> init() async {
    _box = await Hive.openBox<String>('alarms');
    _loadAlarms();
  }

  Future<void> upsert(Alarm alarm) async { /* ... */ }
  Future<void> delete(String id) async { /* ... */ }
}
```

### Next Trigger Calculation Logic
```dart
class NextTriggerCalculator {
  static DateTime? calculateNext(Alarm alarm) {
    if (!alarm.enabled) return null;

    final now = DateTime.now();
    final timezone = tz.getLocation(alarm.timezone);
    final localNow = tz.TZDateTime.from(now, timezone);

    return alarm.recurrence.when(
      oneTime: (date) => _calculateOneTime(date, alarm.timeLocal),
      weekly: (days) => _calculateWeekly(days, alarm.timeLocal, localNow),
    );
  }

  static DateTime _calculateWeekly(Set<int> days, TimeLocal time, DateTime from) {
    // Find next occurrence in selected days
    // Return single DateTime, not multiple instances
  }
}
```

## Integration Points

### With Existing Services
1. **AlarmSchedulerService**: Update to support RecurrenceRule, call NextTriggerCalculator
2. **AlarmSoundService**: Integrate with new AlarmSound model (system/asset/file variants)
3. **NativeAlarmService**: Ensure compatibility with recurring alarm patterns

### With UI Components
1. **Shared Widgets**: Reuse SettingsCard, NameField from modes feature
2. **Theme**: Strictly use AppColors and theme values (no hardcoded colors)
3. **Navigation**: Update app/router.dart with new routes (alarms list, create/edit)

### With Platform Code
1. **Android**: Verify AlarmManager supports recurring alarms (existing implementation)
2. **iOS**: Verify UNNotificationCenter supports recurring notifications (existing implementation)
3. **Permissions**: Notification permissions already handled

## Resolution Summary

**All NEEDS CLARIFICATION items resolved**:
- Language/Version: ✅ Dart 3.9.2 / Flutter 3.35.5
- Dependencies: ✅ All packages identified and validated
- Storage: ✅ Hive with JSON serialization
- Testing: ✅ No requirements for MVP
- Platform: ✅ Android (primary), iOS (secondary)
- Project Type: ✅ Mobile Flutter app
- Performance: ✅ 60fps UI, <500ms scheduling
- Constraints: ✅ Background alarms, offline-first, max 3 missions
- Scale: ✅ Unlimited alarms, local-only

**Ready to proceed to Phase 1: Design & Contracts**

---
*Research completed: 2025-10-12*
