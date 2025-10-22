# Research: Alarm Missions (Phase 1)

**Date**: 2025-10-22
**Feature**: Mission-based alarm dismissal with photo missions
**Status**: Complete

## Research Summary

All technical decisions resolved from Technical Context. No NEEDS CLARIFICATION items remain - all requirements and implementation details specified in feature spec and clarifications session.

---

## 1. Mission Architecture Pattern

### Decision
Use **Strategy Pattern** with extensible mission interface for pluggable mission types

### Rationale
- FR-004 requires supporting future mission types (voice, shake) without breaking changes
- Constitution Principle V emphasizes future-proofing architecture
- Strategy pattern allows each mission type to define its own:
  - Validation logic (photo: accept any, future: AI validation)
  - UI execution screen (camera vs microphone vs accelerometer)
  - Idle timer interaction criteria (camera buttons vs record/replay vs shake detection)
- Enables adding new missions by implementing interface, no core logic changes

### Implementation Approach
```dart
abstract class Mission {
  String get id;
  String get name;
  String get description;
  IconData get icon;
  List<MissionConfigOption> get configOptions;

  // Define mission-specific idle timer interactions
  bool isInteraction(MissionInteraction interaction);

  // Validate mission completion (stubbed for Phase 1)
  Future<MissionResult> validate(MissionAttempt attempt);

  // Build mission-specific execution UI
  Widget buildExecutionScreen(BuildContext context);
}

class PhotoMission implements Mission {
  // Phase 1: Mirror photo mission
  // Future: AI validation via vision API
}
```

### Alternatives Considered
- **Enum-based mission types**: Rejected - requires core logic changes for new missions (violates Open/Closed Principle)
- **Inheritance hierarchy**: Rejected - less flexible than composition, harder to test
- **Plugin system**: Rejected - over-engineered for MVP scope

---

## 2. Idle Timer Persistence (Force-Close Resilience)

### Decision
Use **WorkManager** (Android) / **Background Fetch** (iOS) + shared_preferences for idle timer state persistence

### Rationale
- FR-022: "30-second idle countdown MUST continue running" even when app force-closed
- FR-023: Alarm resumes when timer expires after force-close
- Native background execution required - Flutter alone cannot guarantee timer continuation
- WorkManager (Android) provides guaranteed background task execution
- iOS Background Fetch + local notifications provide equivalent capability

### Implementation Approach
**Android** (via `workmanager` Flutter plugin):
```dart
// When mission starts, schedule WorkManager task
Workmanager().registerOneOffTask(
  "mission_idle_timeout",
  "missionIdleTimeout",
  initialDelay: Duration(seconds: 30),
  inputData: {'alarm_id': alarmId, 'mission_id': missionId},
);

// Save timer start time to shared_preferences
await prefs.setInt('idle_timer_start', DateTime.now().millisecondsSinceEpoch);

// WorkManager callback (runs in background)
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    // Timer expired - trigger alarm resume
    await FlutterLocalNotifications.show(alarmNotification);
    return Future.value(true);
  });
}
```

**iOS** (via `flutter_local_notifications` scheduled notification):
```dart
// Schedule local notification for 30 seconds from now
await flutterLocalNotificationsPlugin.zonedSchedule(
  alarmId,
  'Alarm Timeout',
  'Mission idle timeout expired',
  tz.TZDateTime.now(tz.local).add(Duration(seconds: 30)),
  notificationDetails,
  androidAllowWhileIdle: true,
  uiLocalNotificationDateInterpretation: ...,
);
```

### Alternatives Considered
- **Pure Dart Timer**: Rejected - not guaranteed to run in background, stops on force-close
- **Flutter Isolates**: Rejected - terminated when main isolate dies
- **AlarmManager (Android only)**: Rejected - need cross-platform solution

---

## 3. Camera Permission Flow

### Decision
Use `permission_handler` plugin with explicit permission request on "Try"/"Confirm" tap (FR-035)

### Rationale
- FR-035: Permission requested when user taps "Try" or "Confirm" button
- FR-036: Fallback to mission selection if denied
- `permission_handler` provides unified Android/iOS API
- Requesting at interaction time (not app launch) follows platform best practices
- Clear user context: "Why does this app need camera? → I'm trying a photo mission"

### Implementation Approach
```dart
// In mission_details_sheet.dart
Future<void> _onTryOrConfirmTap() async {
  final status = await Permission.camera.request();

  if (status.isGranted) {
    // Proceed to mission execution or save mission
    if (isTryButton) {
      Navigator.push(context, MissionExecutionPage(mission));
    } else {
      _saveMissionToAlarm();
      Navigator.pop(context);
    }
  } else if (status.isDenied || status.isPermanentlyDenied) {
    // FR-036: Route back to mission selection
    Navigator.popUntil(context, (route) => route.isFirst); // Back to mission selection
    _showPermissionDeniedSnackbar();
  }
}
```

### Alternatives Considered
- **Request on app launch**: Rejected - poor UX, users don't understand context
- **Request on mission execution start**: Rejected - conflicts with FR-035 (must request on Try/Confirm tap)
- **No permission handling**: Rejected - violates Constitution Principle IV (platform-native integration)

---

## 4. Mission-Specific UI Widget Reuse

### Decision
Leverage existing shared widgets (`option_card.dart`, `settings_card.dart`) with theme-based customization

### Rationale
- User requirement: "try to use shared widgets that are all in '/Users/charles.yeh/Documents/Charles/Apps/willup/lib/shared'"
- Existing widgets already follow dark theme (AppColors from lib/app/theme/dark_theme.dart)
- Constitution: "ALL widgets MUST strictly follow theme configured in lib/app/theme/" (no hardcoded colors)
- Reduces development time, maintains visual consistency

### Implementation Approach
**Mission Card** (reuse `option_card.dart` pattern):
```dart
// lib/shared/widgets/option_card.dart exists - adapt for mission cards
class MissionCard extends StatelessWidget {
  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surface, // AppColors.surfaceA20
      child: InkWell(
        onTap: () => _showMissionDetails(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(mission.icon, size: 48, color: theme.colorScheme.primary),
              SizedBox(height: 12),
              Text(mission.name, style: theme.textTheme.titleLarge),
              Text(mission.description, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
```

**Mission Selection Grid** (2-column GridView matching reference screenshots):
```dart
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    childAspectRatio: 1.0,
    crossAxisSpacing: 16,
    mainAxisSpacing: 16,
  ),
  itemCount: missions.length,
  itemBuilder: (context, index) => MissionCard(mission: missions[index]),
)
```

**Bottom Sheet** (reuse `showModalBottomSheet` with theme styling):
- Use `fixed_save_button.dart` pattern for "Try Out" / "Save" buttons
- Theme colors: surface for background, primary for buttons

### Alternatives Considered
- **Build fully custom widgets**: Rejected - violates user requirement to reuse shared widgets
- **Use Material Card with hardcoded colors**: Rejected - violates Constitution theming rule

---

## 5. State Management for Mission Flow

### Decision
Use **Riverpod StateNotifierProvider** for mission selection + execution state

### Rationale
- Technical Context specifies Riverpod for state management
- Mission state is scoped to mission feature (not global app state)
- StateNotifier provides clean state transitions: idle → executing → timeout → success/failure
- Supports idle timer countdown updates (30-second progress bar)

### Implementation Approach
```dart
// Mission selection state
class MissionStateNotifier extends StateNotifier<MissionState> {
  MissionStateNotifier() : super(MissionState.initial());

  void selectMission(Mission mission) {
    state = state.copyWith(selectedMission: mission);
  }

  void setConfiguration(MissionConfigOption config) {
    state = state.copyWith(selectedConfig: config);
  }
}

final missionProvider = StateNotifierProvider<MissionStateNotifier, MissionState>(
  (ref) => MissionStateNotifier(),
);

// Mission execution state with idle timer
class MissionExecutionNotifier extends StateNotifier<MissionExecutionState> {
  Timer? _idleTimer;

  void startMission() {
    state = MissionExecutionState.executing(remainingSeconds: 30);
    _startIdleTimer();
  }

  void onMissionInteraction() {
    _idleTimer?.cancel();
    state = state.copyWith(remainingSeconds: 30);
    _startIdleTimer();
  }

  void _startIdleTimer() {
    _idleTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (state.remainingSeconds == 0) {
        timer.cancel();
        state = MissionExecutionState.timedOut();
      } else {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      }
    });
  }
}
```

### Alternatives Considered
- **StatefulWidget + setState**: Rejected - harder to test, couples UI to logic
- **BLoC pattern**: Rejected - more boilerplate than needed, Riverpod already chosen
- **GetX**: Rejected - not specified in Technical Context

---

## 6. Navigation Integration with Existing Missions Button

### Decision
Use **go_router** named route for mission selection page, linked from existing Missions button

### Rationale
- User requirement: "link it to the existing button of Missions"
- Technical Context specifies `go_router` for navigation
- Named routes provide type-safe navigation with parameters (e.g., alarm ID when adding mission)
- Deep linking support (future: open mission selection from alarm notification)

### Implementation Approach
```dart
// In go_router configuration
GoRoute(
  path: '/missions',
  name: 'missions',
  builder: (context, state) => MissionSelectionPage(
    alarmId: state.queryParameters['alarmId'],
  ),
),
GoRoute(
  path: '/missions/execute',
  name: 'missionExecution',
  builder: (context, state) => MissionExecutionPage(
    mission: state.extra as Mission,
  ),
),
GoRoute(
  path: '/missions/success',
  name: 'missionSuccess',
  builder: (context, state) => MissionSuccessPage(),
),

// From existing Missions button
ElevatedButton(
  onPressed: () => context.go('/missions'),
  child: Text('Missions'),
),
```

### Alternatives Considered
- **Navigator.push with MaterialPageRoute**: Rejected - doesn't integrate with existing go_router setup
- **Declarative routes with Page**: Rejected - over-engineered for simple navigation flow

---

## 7. Theme Color Usage (Reference Screenshots)

### Decision
Strictly follow `lib/app/theme/dark_theme.dart` AppColors palette, no hardcoded colors

### Rationale
- User requirement: "use the theme color for all implementation"
- Constitution: "ALL widgets MUST strictly follow theme...Hardcoded colors FORBIDDEN"
- Reference screenshots show dark background with teal/cyan accents - matches AppColors.primaryA10-60
- Mission cards use surfaceA20 (dark gray card background)
- Icons/text use primaryA10 (teal accent)

### Color Mapping
**From dark_theme.dart**:
- **Background**: `AppColors.surfaceA10` (#121212) - scaffold background
- **Card surface**: `AppColors.surfaceA20` (#282828) - mission cards
- **Primary accent**: `AppColors.primaryA10` (#77DAC8) - icons, buttons, selected state
- **Text primary**: `Colors.white`
- **Text secondary**: `AppColors.surfaceA60` (#8B8B8B) - descriptions
- **Button background**: `AppColors.primaryA20` (#88DECE) - action buttons

**UI Application**:
- Mission card background: `theme.colorScheme.surface` → surfaceA20
- Mission icon color: `theme.colorScheme.primary` → primaryA10
- Button colors: Use `ElevatedButton` (theme defines primaryA20 background)
- Progress bar: `primaryA10` for active, `surfaceA40` for track

### Alternatives Considered
- **Define new colors**: Rejected - violates Constitution, existing palette sufficient
- **Use Material defaults**: Rejected - doesn't match reference screenshots

---

## Open Questions / Deferred Decisions

**None** - all technical decisions resolved. Feature spec + clarifications session provided complete requirements.

---

## Next Phase

**Phase 1: Design & Contracts** - Generate data models, API contracts (navigation/state interfaces), and quickstart scenarios based on research decisions above.
