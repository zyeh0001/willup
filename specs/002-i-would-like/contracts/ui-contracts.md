# UI Contracts: Alarms List and Complete Alarm Configuration

**Feature Branch**: `002-i-would-like`
**Date**: 2025-10-12

## Overview
This document defines the UI interaction contracts (screen flows, component APIs, and navigation contracts) for the alarm management feature. Since this is a mobile Flutter app with local storage (not a web API), contracts focus on UI component interfaces and user interactions.

## Screen Contracts

### 1. Alarms List Page (Home)
**Route**: `/alarms` (default home route)

**Contract**: `AlarmsPage`

**Responsibilities**:
- Display all alarms from `alarmsProvider` in card format
- Show empty state when no alarms exist
- Navigate to create alarm screen via FAB
- Navigate to edit alarm screen via card tap
- Toggle alarm enabled/disabled state
- Delete alarms via popup menu

**Input**: None (reads from global alarms provider)

**Output**: Navigation to create/edit screens

**UI Components**:
```dart
class AlarmsPage extends ConsumerWidget {
  // Provider: watch alarmsProvider for reactive updates
  // FAB: Navigate to /alarms/create
  // AlarmCard: Navigate to /alarms/edit/:id
  // Empty state: "No alarms yet" message + create button
}
```

**User Interactions**:
1. **View alarm list**: Renders all alarms, sorted by nextTriggerAtLocal
2. **Toggle alarm**: `onChanged` → call `alarmsProvider.toggleEnabled(alarmId)`
3. **Tap alarm card**: Navigate to `/alarms/edit/:id` with alarm object
4. **Tap FAB (+)**: Navigate to `/alarms/create`
5. **Delete alarm**: PopupMenuButton → confirmation dialog → `alarmsProvider.delete(alarmId)`

**Navigation Contract**:
- Entry: App launch (default route)
- Exit: `/alarms/create`, `/alarms/edit/:id`, or `/` (if not default home)

### 2. Create/Edit Alarm Screen
**Route**: `/alarms/create` (create), `/alarms/edit/:id` (edit)

**Contract**: `CreateEditAlarmScreen`

**Responsibilities**:
- Display alarm configuration form
- Pre-fill fields for edit mode
- Validate user input
- Save alarm configuration
- Navigate to modal sheets for sound/snooze selection

**Input**:
- Edit mode: `Alarm? alarm` (existing alarm object)
- Create mode: `null` (defaults)

**Output**:
- Success: `pop(true)` (alarm saved)
- Cancel: `pop(false)` (discard changes)

**UI Components**:
```dart
class CreateEditAlarmScreen extends StatefulWidget {
  final Alarm? alarm; // null = create, non-null = edit

  // Sections:
  // - TimeSection: Time picker with AM/PM
  // - DaySection: Day selector (M T W T F S S)
  // - NameSection: Text input for alarm name
  // - MissionSection: Selected missions list (max 3)
  // - OptionsSection: Sound, vibration, snooze, extra load cards
  // - SaveSection: Fixed save button at bottom
}
```

**User Interactions**:
1. **Select time**: TimeSection → show time picker → update state
2. **Select days**: DaySection → toggle day chips → update selectedDays
3. **Enter name**: NameSection → text field → update alarmName
4. **Configure sound**: Tap sound card → showModalBottomSheet (SoundPickerModal)
5. **Configure snooze**: Tap snooze card → showModalBottomSheet (SnoozeConfigModal)
6. **Toggle vibration**: Switch → update vibrationEnabled
7. **Toggle extra load**: Switch → update volumeRampEnabled
8. **Save**: Validate → create/update Alarm → alarmsProvider.upsert() → pop(true)

**Validation Rules**:
- Time: Valid 1-12 (hour) + 0-59 (minute)
- Days: At least one day selected (for recurring) or one-time
- Name: Non-empty, max 50 characters
- Missions: Max 3 missions
- Sound: Must select valid sound (default if none)

**Navigation Contract**:
- Entry: From AlarmsPage (create/edit navigation)
- Exit: Pop to AlarmsPage with result (true/false)
- Modal: Sound picker, snooze config (bottom sheets)

### 3. Sound Picker Modal
**Route**: N/A (modal bottom sheet)

**Contract**: `SoundPickerModal`

**Responsibilities**:
- Display system ringtones list
- Display "Local music" option
- Allow sound selection
- Return selected sound

**Input**: `AlarmSound? currentSound` (current selection)

**Output**: `AlarmSound?` (selected sound or null if cancelled)

**UI Components**:
```dart
class SoundPickerModal extends StatefulWidget {
  final AlarmSound? currentSound;

  // Components:
  // - System ringtones list (fetched from flutter_ringtone_player)
  // - "Local music" option (opens file_picker)
  // - Save button (returns selected sound)
}
```

**User Interactions**:
1. **View system ringtones**: Load platform ringtones → display list
2. **Select ringtone**: Tap ringtone → preview sound → mark selected
3. **Select local music**: Tap "Local music" → file_picker → select audio → mark selected
4. **Save**: Return `AlarmSound.systemRingtone()` or `AlarmSound.fileUri()` → pop(sound)
5. **Cancel**: Pop with null

**Contract Specification**:
```dart
Future<AlarmSound?> showSoundPickerModal(
  BuildContext context,
  AlarmSound? currentSound,
) async {
  return showModalBottomSheet<AlarmSound>(
    context: context,
    showDragHandle: true,
    builder: (context) => SoundPickerModal(currentSound: currentSound),
  );
}
```

### 4. Snooze Config Modal
**Route**: N/A (modal bottom sheet)

**Contract**: `SnoozeConfigModal`

**Responsibilities**:
- Display snooze count selector (1-5)
- Display snooze interval selector (minutes)
- Return snooze configuration

**Input**: `SnoozeConfig? currentConfig`

**Output**: `SnoozeConfig?` (selected config or null if cancelled)

**UI Components**:
```dart
class SnoozeConfigModal extends StatefulWidget {
  final SnoozeConfig? currentConfig;

  // Components:
  // - Snooze count picker (1-5)
  // - Interval picker (1, 5, 10, 15, 30 minutes)
  // - Save button
}
```

**User Interactions**:
1. **Select count**: Number picker → 1-5 → update count
2. **Select interval**: Dropdown or picker → [1, 5, 10, 15, 30] → update interval
3. **Save**: Return `SnoozeConfig(enabled: true, maxCount, intervalMinutes)` → pop(config)
4. **Cancel**: Pop with null

**Contract Specification**:
```dart
Future<SnoozeConfig?> showSnoozeConfigModal(
  BuildContext context,
  SnoozeConfig? currentConfig,
) async {
  return showModalBottomSheet<SnoozeConfig>(
    context: context,
    showDragHandle: true,
    builder: (context) => SnoozeConfigModal(currentConfig: currentConfig),
  );
}
```

### 5. Alarm Card Component
**Contract**: Reusable widget for alarm list display

**Responsibilities**:
- Display alarm preview info (time, name, days)
- Show enable/disable toggle
- Show delete popup menu
- Handle tap navigation

**Input**: `Alarm alarm`, callbacks

**Output**: User actions (tap, toggle, delete)

**UI Components**:
```dart
class AlarmCard extends StatelessWidget {
  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onDelete;

  // Layout:
  // - Left: Alarm icon (clock)
  // - Center: Time (large), Name (medium), Days (small)
  // - Right: Toggle switch + PopupMenuButton (delete)
}
```

**Day Display Logic** (from spec):
- Single day: Full name (e.g., "SUN")
- Multiple days: `M•T•W` with dots above selected days (visual indicator)

**Visual Contract**:
```
┌─────────────────────────────────────┐
│ 🕐  6:30 AM                        ⋮ │
│     Gym Workout          [Toggle]   │
│     M•T•W (dots above)              │
└─────────────────────────────────────┘
```

## Provider Contracts

### 1. Alarms Provider
**Contract**: `alarmsProvider` (StateNotifier<List<Alarm>>)

**Responsibilities**:
- Manage global alarm list state
- CRUD operations (create, read, update, delete)
- Persist changes to repository
- Notify listeners on changes

**Methods**:
```dart
class AlarmsNotifier extends StateNotifier<List<Alarm>> {
  final AlarmRepository _repository;

  // Create or update alarm
  Future<void> upsert(Alarm alarm) async {
    await _repository.upsert(alarm);
    // Update next trigger
    final updated = alarm.copyWith(
      nextTriggerAtLocal: NextTriggerCalculator.calculateNext(alarm),
    );
    await _repository.upsert(updated);
    state = await _repository.getAll();
  }

  // Delete alarm
  Future<void> delete(String id) async {
    await _repository.delete(id);
    state = await _repository.getAll();
  }

  // Toggle enabled state
  Future<void> toggleEnabled(String id) async {
    final alarm = state.firstWhere((a) => a.id == id);
    final updated = alarm.copyWith(
      enabled: !alarm.enabled,
      nextTriggerAtLocal: !alarm.enabled
        ? NextTriggerCalculator.calculateNext(alarm.copyWith(enabled: true))
        : null,
    );
    await upsert(updated);
  }

  // Get alarm by ID
  Alarm? getById(String id) {
    return state.where((a) => a.id == id).firstOrNull;
  }
}

final alarmsProvider = StateNotifierProvider<AlarmsNotifier, List<Alarm>>((ref) {
  return AlarmsNotifier(ref.watch(alarmRepositoryProvider));
});
```

### 2. Alarm Repository Provider
**Contract**: `alarmRepositoryProvider` (Provider<AlarmRepository>)

**Responsibilities**:
- Provide singleton AlarmRepository instance
- Ensure initialization before use

**Implementation**:
```dart
final alarmRepositoryProvider = Provider<AlarmRepository>((ref) {
  return AlarmRepository.instance;
});

// Usage in app initialization:
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AlarmRepository.instance.init(); // Initialize Hive box
  runApp(ProviderScope(child: MyApp()));
}
```

## Navigation Contracts

### Route Table
```dart
// lib/app/router.dart (go_router configuration)

final router = GoRouter(
  initialLocation: '/alarms',
  routes: [
    GoRoute(
      path: '/alarms',
      builder: (context, state) => const AlarmsPage(),
      routes: [
        GoRoute(
          path: 'create',
          builder: (context, state) => const CreateEditAlarmScreen(alarm: null),
        ),
        GoRoute(
          path: 'edit/:id',
          builder: (context, state) {
            final alarmId = state.pathParameters['id']!;
            final alarm = /* fetch from provider */;
            return CreateEditAlarmScreen(alarm: alarm);
          },
        ),
      ],
    ),
    // Existing routes: /modes, /alarm-ringing, /missions, etc.
  ],
);
```

### Navigation Flow
```
AlarmsPage (/)
  ├→ CreateEditAlarmScreen (/alarms/create)
  │    ├→ SoundPickerModal (bottom sheet)
  │    └→ SnoozeConfigModal (bottom sheet)
  ├→ CreateEditAlarmScreen (/alarms/edit/:id)
  │    ├→ SoundPickerModal (bottom sheet)
  │    └→ SnoozeConfigModal (bottom sheet)
  └→ (Alarm fires)
       └→ AlarmRingingScreen (existing flow)
```

## Component Interaction Contracts

### 1. Time Selection Flow
```
User taps time card
  ↓
showModalBottomSheet(TimePickerModal)
  ↓
User selects time (hour:minute AM/PM)
  ↓
Modal returns TimeLocal(hour, minute)
  ↓
Update CreateEditAlarmScreen state
  ↓
Display selected time on card
```

### 2. Day Selection Flow
```
User taps day chip (M/T/W/T/F/S/S)
  ↓
Toggle day in selectedDays Set
  ↓
Update UI (dot indicator above selected days)
  ↓
Store in state for alarm creation
```

### 3. Sound Selection Flow
```
User taps sound card
  ↓
showSoundPickerModal(currentSound)
  ↓
Modal displays system ringtones + local music option
  ↓
User selects ringtone → preview plays
  ↓
User taps "Save"
  ↓
Modal returns AlarmSound
  ↓
Update CreateEditAlarmScreen state
  ↓
Display sound name on card
```

### 4. Save Alarm Flow
```
User taps "Save" button
  ↓
Validate all fields (time, days, name, etc.)
  ↓
Create Alarm object with all config
  ↓
Calculate nextTriggerAtLocal
  ↓
Call alarmsProvider.upsert(alarm)
  ↓
Repository persists to Hive
  ↓
Schedule alarm with AlarmSchedulerService
  ↓
Pop to AlarmsPage with success
  ↓
Show snackbar "Alarm set for [time]"
```

## Testing Contracts (No tests for MVP, contracts for future)

### Widget Test Scenarios
```dart
// Example test contracts (for future implementation)

testWidgets('AlarmsPage displays empty state when no alarms', (tester) async {
  // GIVEN: alarmsProvider returns empty list
  // WHEN: AlarmsPage is rendered
  // THEN: "No alarms yet" message is displayed
});

testWidgets('AlarmCard displays correct preview info', (tester) async {
  // GIVEN: Alarm with time 6:30 AM, name "Gym", days [Mon, Wed, Fri]
  // WHEN: AlarmCard is rendered
  // THEN: Time "6:30 AM" is displayed
  // AND: Name "Gym" is displayed
  // AND: Days "M•W•F" with dots above M, W, F
});

testWidgets('CreateEditAlarmScreen saves alarm on save button tap', (tester) async {
  // GIVEN: User enters time, days, name, sound
  // WHEN: User taps "Save" button
  // THEN: alarmsProvider.upsert() is called with correct Alarm
  // AND: Screen pops with result true
});
```

## Error Handling Contracts

### Validation Errors
- **Invalid time**: Show snackbar "Please select a valid time"
- **No days selected**: Show snackbar "Please select at least one day"
- **Empty name**: Show snackbar "Please enter an alarm name"
- **Max missions exceeded**: Disable "Add mission" button, show "Max 3 missions"

### Persistence Errors
- **Repository failure**: Show snackbar "Failed to save alarm. Please try again."
- **Scheduling failure**: Show snackbar "Failed to schedule alarm. Check permissions."

### Navigation Errors
- **Invalid alarm ID**: Navigate to `/alarms` (list page) with error snackbar
- **Missing route params**: Log error, navigate to home

## Summary

**Total Contracts**:
- 5 Screen contracts (AlarmsPage, CreateEditAlarmScreen, SoundPickerModal, SnoozeConfigModal, AlarmCard)
- 2 Provider contracts (alarmsProvider, alarmRepositoryProvider)
- 1 Navigation contract (route table)
- 4 Interaction flows (time, day, sound, save)
- Error handling contracts

**Key Principles**:
- Unidirectional data flow (Provider → UI → User action → Provider)
- Clear input/output contracts for all screens
- Modal bottom sheets for configuration (sound, snooze)
- Validation at save time (fail fast with clear errors)
- Persistence through repository layer (Hive)

---
*UI contracts defined: 2025-10-12*
*Follows Flutter best practices and existing app patterns (modes feature)*
