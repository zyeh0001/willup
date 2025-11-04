# State Provider Contract: Alarm Missions

**Date**: 2025-10-22
**Feature**: Riverpod state management for mission feature

---

## Provider Hierarchy

```
┌──────────────────────────────┐
│  missionDefinitionsProvider  │ (Provider - static)
│  → List<Mission>             │
└──────────────────────────────┘
              │
              ↓ consumed by
┌──────────────────────────────┐
│  missionStateProvider        │ (StateNotifierProvider)
│  → MissionSelectionState     │
└──────────────────────────────┘
              │
              ↓ consumes
┌──────────────────────────────┐
│ missionExecutionProvider     │ (StateNotifierProvider)
│ → MissionExecutionState      │
└──────────────────────────────┘
              │
              ↓ consumes
┌──────────────────────────────┐
│  alarmProvider               │ (StateNotifierProvider - existing)
│  → List<Alarm>               │
└──────────────────────────────┘
```

---

## 1. missionDefinitionsProvider

**Type**: `Provider<List<Mission>>`
**Scope**: Global (app-wide)
**Purpose**: Provides list of available mission types (hardcoded for Phase 1)

**State**: Immutable list of Mission implementations

**Interface**:
```dart
final missionDefinitionsProvider = Provider<List<Mission>>((ref) {
  return [
    PhotoMission(), // Phase 1: Only mirror photo mission
    // Future: VoiceMission(), ShakeMission()
  ];
});
```

**State Changes**: None (static provider)

**Consumed By**:
- Mission Selection Page (to display mission grid)
- Mission Details Sheet (to retrieve mission by ID)

---

## 2. missionStateProvider

**Type**: `StateNotifierProvider<MissionStateNotifier, MissionSelectionState>`
**Scope**: Feature-scoped (missions feature)
**Purpose**: Manages mission selection UI state

**State Model**:
```dart
@freezed
class MissionSelectionState with _$MissionSelectionState {
  factory MissionSelectionState({
    @Default(null) Mission? selectedMission,
    @Default({}) Map<String, dynamic> selectedConfig,
    @Default(null) String? alarmId, // If selecting for specific alarm
    @Default(false) bool isLoading,
    @Default(null) String? error,
  }) = _MissionSelectionState;
}
```

**Methods**:
| Method | Parameters | Description | Source |
|--------|------------|-------------|--------|
| `selectMission` | `Mission mission` | User taps mission card | FR-005 |
| `updateConfig` | `String key, dynamic value` | User selects config option | FR-007 |
| `requestCameraPermission` | - | Request permission for photo mission | FR-035 |
| `saveMissionToAlarm` | `String alarmId` | Save config to alarm | FR-009 |
| `reset` | - | Clear selection state | - |

**State Transitions**:
```
Initial State: {selectedMission: null, selectedConfig: {}}
     │
     ↓ selectMission(photoMission)
{selectedMission: photoMission, selectedConfig: {}}
     │
     ↓ updateConfig("photoType", "mirror")
{selectedMission: photoMission, selectedConfig: {"photoType": "mirror"}}
     │
     ↓ saveMissionToAlarm("alarm_123")
{isLoading: true} → alarm updated → {isLoading: false} → reset()
```

**Consumed By**:
- Mission Selection Page
- Mission Details Sheet

**Notifies**:
- `alarmProvider` (to update alarm with mission config)

---

## 3. missionExecutionProvider

**Type**: `StateNotifierProvider<MissionExecutionNotifier, MissionExecutionState>`
**Scope**: Feature-scoped (missions feature)
**Purpose**: Manages mission execution + idle timer

**State Model**:
```dart
@freezed
class MissionExecutionState with _$MissionExecutionState {
  factory MissionExecutionState({
    required MissionState status, // idle, executing, timedOut, completed
    @Default(30) int remainingSeconds,
    @Default(null) Mission? currentMission,
    @Default(null) String? alarmId,
    @Default(false) bool isDemo,
    @Default([]) List<MissionAttempt> attempts,
    @Default(null) MissionResult? lastResult,
    @Default(null) String? error,
  }) = _MissionExecutionState;
}
```

**Methods**:
| Method | Parameters | Description | Source |
|--------|------------|-------------|--------|
| `startMission` | `Mission mission, String? alarmId, bool isDemo` | Begin mission execution, start idle timer | FR-024, FR-027 |
| `onInteraction` | `MissionInteraction type` | User performs mission action, reset timer if valid | FR-028 |
| `submitAttempt` | `MissionAttempt attempt` | Submit photo for validation | FR-038, FR-039 |
| `onTimeout` | - | 30 seconds elapsed with no interaction | FR-029 |
| `completeMission` | `MissionResult result` | Mission successfully validated | FR-032 |
| `reset` | - | Clear execution state | - |

**State Transitions**:
```
Initial: {status: idle, remainingSeconds: 30}
     │
     ↓ startMission(photoMission, "alarm_123", false)
{status: executing, remainingSeconds: 30, currentMission: photoMission, alarmId: "alarm_123"}
     │
     ├→ onInteraction(cameraCapture) every X seconds
     │   → remainingSeconds reset to 30
     │
     ├→ 30s elapse with no interaction
     │   → {status: timedOut} → navigate to alarm ringing
     │
     └→ submitAttempt(photo) + validation success
         → {status: completed, lastResult: success} → navigate to success page
```

**Idle Timer Logic**:
```dart
Timer? _idleTimer;

void startMission(...) {
  state = MissionExecutionState(status: MissionState.executing, ...);
  _startIdleTimer();
  _persistStateToStorage(); // FR-022 force-close resilience
}

void _startIdleTimer() {
  _idleTimer?.cancel();
  _idleTimer = Timer.periodic(Duration(seconds: 1), (timer) {
    if (state.remainingSeconds == 0) {
      timer.cancel();
      onTimeout();
    } else {
      state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      _persistStateToStorage();
    }
  });
}

void onInteraction(MissionInteraction type) {
  if (state.currentMission!.isInteraction(type)) {
    _idleTimer?.cancel();
    state = state.copyWith(remainingSeconds: 30);
    _startIdleTimer();
    _persistStateToStorage();
  }
}
```

**Persistence** (FR-022):
```dart
void _persistStateToStorage() async {
  final prefs = await SharedPreferences.getInstance();
  final key = 'mission_progress_${state.alarmId}';
  await prefs.setString(key, jsonEncode(state.toJson()));
}

// On app restart, restore state
void restoreStateIfExists(String alarmId) async {
  final prefs = await SharedPreferences.getInstance();
  final key = 'mission_progress_$alarmId';
  final json = prefs.getString(key);
  if (json != null) {
    state = MissionExecutionState.fromJson(jsonDecode(json));
    if (state.status == MissionState.executing) {
      _startIdleTimer(); // Resume timer
    }
  }
}
```

**Consumed By**:
- Mission Execution Page
- Alarm Ringing Page (to check if mission active)

**Notifies**:
- Navigation (via listen in build method) when state → timedOut or completed

---

## 4. alarmProvider (Existing - Extended)

**Type**: `StateNotifierProvider<AlarmNotifier, List<Alarm>>`
**Scope**: Global (app-wide)
**Purpose**: Manages alarm list including mission assignments

**NEW Methods** (additions only):
| Method | Parameters | Description | Source |
|--------|------------|-------------|--------|
| `addMissionToAlarm` | `String alarmId, MissionConfiguration config` | Attach mission to alarm | FR-013 |
| `removeMissionFromAlarm` | `String alarmId` | Remove mission from alarm | FR-013 |
| `updateDndOverride` | `String alarmId, bool override` | Set DND override | FR-015 |

**Existing Methods** (unchanged):
- `createAlarm`, `updateAlarm`, `deleteAlarm`, `toggleAlarm`, etc.

**State Changes** (for missions):
```dart
void addMissionToAlarm(String alarmId, MissionConfiguration config) {
  state = state.map((alarm) {
    if (alarm.id == alarmId) {
      return alarm.copyWith(missionConfig: config);
    }
    return alarm;
  }).toList();
  _persistAlarms(); // Save to shared_preferences
}
```

**Consumed By**:
- Alarm List Page
- Alarm Edit Page
- Mission Selection (to save mission)
- Alarm Ringing Page (to check mission assignment)

---

## Provider Dependencies

```dart
// missions/providers/mission_state_provider.dart
final missionStateProvider = StateNotifierProvider<MissionStateNotifier, MissionSelectionState>((ref) {
  return MissionStateNotifier(
    alarmNotifier: ref.read(alarmProvider.notifier),
  );
});

// missions/providers/mission_execution_provider.dart
final missionExecutionProvider = StateNotifierProvider<MissionExecutionNotifier, MissionExecutionState>((ref) {
  return MissionExecutionNotifier(
    alarmNotifier: ref.read(alarmProvider.notifier),
  );
});
```

---

## Error Handling

### Camera Permission Denied (FR-036)
```dart
// In missionStateProvider
Future<void> requestCameraPermission() async {
  final status = await Permission.camera.request();
  if (status.isDenied || status.isPermanentlyDenied) {
    state = state.copyWith(error: "Camera permission required");
    // UI will show snackbar and navigate back to mission selection
  }
}
```

### Storage Full (FR-042)
```dart
// In missionExecutionProvider
Future<void> submitAttempt(MissionAttempt attempt) async {
  try {
    final result = await state.currentMission!.validate(attempt);
    if (result.success) {
      completeMission(result);
      if (result.message != null) {
        // UI shows warning snackbar: "Storage full - photo not saved"
      }
    }
  } catch (e) {
    state = state.copyWith(error: e.toString());
  }
}
```

### Force-Close Recovery (FR-022, FR-023)
```dart
// On app restart, check for persisted mission state
void initializeApp() {
  final executionNotifier = ref.read(missionExecutionProvider.notifier);
  final alarms = ref.read(alarmProvider);

  for (final alarm in alarms) {
    executionNotifier.restoreStateIfExists(alarm.id);
    if (executionNotifier.state.status == MissionState.executing) {
      // Check if timer expired during force-close
      final elapsed = DateTime.now().difference(executionNotifier.state.startTime).inSeconds;
      if (elapsed >= 30) {
        // Timer expired - navigate to alarm ringing
        context.go('/alarm/ringing/${alarm.id}');
      } else {
        // Timer still active - resume countdown
        executionNotifier.state = executionNotifier.state.copyWith(
          remainingSeconds: 30 - elapsed,
        );
      }
    }
  }
}
```

---

## Widget Integration

### Mission Selection Page
```dart
class MissionSelectionPage extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missions = ref.watch(missionDefinitionsProvider);
    final state = ref.watch(missionStateProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Choose a Mission')),
      body: GridView.builder(
        itemCount: missions.length,
        itemBuilder: (context, index) {
          return MissionCard(
            mission: missions[index],
            onTap: () {
              ref.read(missionStateProvider.notifier).selectMission(missions[index]);
              _showMissionDetailsSheet(context, missions[index]);
            },
          );
        },
      ),
    );
  }
}
```

### Mission Execution Page
```dart
class MissionExecutionPage extends ConsumerStatefulWidget {
  @override
  _MissionExecutionPageState createState() => _MissionExecutionPageState();
}

class _MissionExecutionPageState extends ConsumerState<MissionExecutionPage> {
  @override
  void initState() {
    super.initState();
    ref.read(missionExecutionProvider.notifier).startMission(widget.mission, widget.alarmId, widget.isDemo);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(missionExecutionProvider);

    // Listen for state changes
    ref.listen(missionExecutionProvider, (previous, next) {
      if (next.status == MissionState.timedOut && !next.isDemo) {
        context.go('/alarm/ringing/${next.alarmId}');
      } else if (next.status == MissionState.completed && !next.isDemo) {
        context.go('/missions/success?alarmId=${next.alarmId}');
      } else if (next.status == MissionState.completed && next.isDemo) {
        Navigator.pop(context);
      }
    });

    return Scaffold(
      body: Column(
        children: [
          LinearProgressIndicator(value: state.remainingSeconds / 30), // FR-026
          Expanded(child: state.currentMission!.buildExecutionScreen(context)),
        ],
      ),
    );
  }
}
```

---

## Next Contract

Camera Service Contract: Wrapper for camera plugin with permission handling and photo capture.
