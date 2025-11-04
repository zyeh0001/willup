# Tasks: Alarm Missions (Phase 1)

**Input**: Design documents from `/Users/charles.yeh/Documents/Charles/Apps/willup/specs/001-alarm-missions-phase/`
**Prerequisites**: plan.md, research.md, data-model.md, contracts/navigation_contract.md, contracts/state_provider_contract.md, quickstart.md

## Execution Flow (main)
```
1. Load plan.md from feature directory ✓
   → Tech stack: Flutter 3.35.5, Dart ^3.9.2, Riverpod, go_router
   → Structure: lib/features/missions/ (feature-first architecture)
2. Load optional design documents ✓
   → data-model.md: 10 entities (Mission, PhotoMission, MissionConfiguration, etc.)
   → contracts/: navigation_contract.md, state_provider_contract.md
   → research.md: 7 technical decisions (Strategy Pattern, WorkManager persistence, etc.)
3. Generate tasks by category ✓
   → Setup: Dependencies, directory structure
   → Core: Models (freezed), Services, Providers (Riverpod)
   → UI: Screens, Widgets (user priority: Mission Selection FIRST)
   → Integration: Navigation (go_router), Alarm model extension
4. Apply task rules ✓
   → Different files = mark [P] for parallel
   → Same file = sequential (no [P])
   → NO TESTS per user requirement ("remove all tests in the plan")
5. Number tasks sequentially (T001, T002...) ✓
6. User priority applied: Mission Selection Page first for easier testing ✓
```

## Format: `[ID] [P?] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- Include exact file paths in descriptions
- **NO TEST TASKS** - Implementation only per user requirement

## Path Conventions
Flutter mobile project structure:
- Models: `lib/features/missions/models/`
- Services: `lib/features/missions/services/`
- Providers: `lib/features/missions/providers/`
- Screens: `lib/features/missions/screens/`
- Widgets: `lib/features/missions/widgets/`
- Existing alarm: `lib/features/alarm/models/alarm.dart`
- Shared widgets: `lib/shared/widgets/`
- Theme: `lib/app/theme/dark_theme.dart`

---

## Phase 3.1: Setup & Dependencies

- [ ] **T001** Add mission feature dependencies to `pubspec.yaml`
  - Add `camera: ^latest` for photo mission camera access
  - Add `image_picker: ^latest` as alternative camera option
  - Add `permission_handler: ^latest` for camera permissions (FR-035)
  - Add `workmanager: ^latest` for background idle timer persistence (Android, FR-022)
  - Verify `riverpod`, `freezed`, `freezed_annotation`, `json_serializable`, `go_router` already present
  - Run `flutter pub get`
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/pubspec.yaml`

- [ ] **T002** Create missions feature directory structure
  - Create `lib/features/missions/` directory
  - Create subdirectories: `models/`, `services/`, `providers/`, `screens/`, `widgets/`
  - **Directories**:
    - `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/models/`
    - `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/services/`
    - `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/providers/`
    - `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/screens/`
    - `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/widgets/`

---

## Phase 3.2: Data Models (Parallelizable)

**CRITICAL**: All tasks T003-T007 can run in parallel (different files, no dependencies)

- [ ] **T003 [P]** Create `MissionState` and `MissionInteraction` enums
  - Create `MissionState` enum: idle, executing, paused, timedOut, completed, failed
  - Create `MissionInteraction` enum: cameraCapture, cameraPreview, cameraRetake, voiceRecord, voiceReplay, shake
  - Create `MissionConfigOption` class: key, label, value fields
  - Create `MissionResult` class: success (bool), message (String?), reason (String?)
  - Create `MissionAttempt` class: timestamp, photoPath?, validationResult
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/models/mission_enums.dart`

- [ ] **T004 [P]** Create `MissionConfiguration` freezed model with JSON serialization
  - Add `@freezed` annotation
  - Fields: `missionType` (String), `configValues` (Map<String, dynamic>), `createdAt` (DateTime)
  - Add `fromJson` and `toJson` factory methods
  - Run `flutter pub run build_runner build --delete-conflicting-outputs` after creation
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/models/mission_configuration.dart`

- [ ] **T005 [P]** Create `MissionProgress` freezed model with JSON serialization
  - Add `@freezed` annotation
  - Fields: `alarmId` (String), `state` (MissionState), `startTime` (DateTime), `remainingSeconds` (int), `lastInteractionTime` (DateTime), `attempts` (List<MissionAttempt>), `persistedToStorage` (bool, default false)
  - Add `fromJson` and `toJson` factory methods for shared_preferences persistence (FR-022)
  - Run `flutter pub run build_runner build --delete-conflicting-outputs`
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/models/mission_progress.dart`

- [ ] **T006 [P]** Create `Mission` abstract class (Strategy Pattern)
  - Abstract getters: `id`, `name`, `description`, `icon` (IconData), `configOptions` (List<MissionConfigOption>)
  - Abstract methods:
    - `Future<MissionResult> validate(MissionAttempt attempt)` - validation logic
    - `Widget buildExecutionScreen(BuildContext context)` - mission-specific UI
    - `bool isInteraction(MissionInteraction interaction)` - idle timer reset criteria
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/models/mission.dart`

- [ ] **T007 [P]** Create `PhotoMission` class implementing `Mission`
  - Implement `Mission` interface
  - Hardcoded values:
    - `id`: "photo_mirror"
    - `name`: "Take a Photo in Front of a Mirror"
    - `description`: "Capture your reflection to prove you're up"
    - `icon`: Icons.camera_alt
    - `configOptions`: [SelfieOption, MirrorOption] (photoType: selfie/mirror)
  - `validate()`: Phase 1 always returns `MissionResult(success: true)` (FR-039 - stubbed validation)
  - Handle storage full: catch storage exception, return success with warning message (FR-042)
  - `buildExecutionScreen()`: Return `PhotoMissionExecutionScreen` widget (forward reference)
  - `isInteraction()`: Return true for cameraCapture, cameraPreview, cameraRetake (FR-028 clarification)
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/models/photo_mission.dart`

---

## Phase 3.3: Services (Depend on Models)

- [ ] **T008 [P]** Create `CameraService` wrapper for camera access and permissions
  - Wrap `camera` or `image_picker` plugin
  - Method: `Future<PermissionStatus> requestCameraPermission()` - Request permission (FR-035)
  - Method: `Future<String?> capturePhoto()` - Open camera, capture photo, return file path
  - Handle permission denial: return null if denied
  - Handle storage full: catch exception, return null (validated in PhotoMission.validate per FR-042)
  - Use `permission_handler` for permission requests
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/services/camera_service.dart`

- [ ] **T009 [P]** Create `MissionValidator` service (stubbed for Phase 1)
  - Method: `Future<MissionResult> validatePhoto(String photoPath, String missionType)`
  - Phase 1: Always return `MissionResult(success: true)` (FR-039)
  - Add TODO comment: "Future: Implement AI mirror detection (FR-040)"
  - Method: `MissionResult handleStorageFull()` - Return success with warning message (FR-042)
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/services/mission_validator.dart`

- [ ] **T010** Create `IdleTimerService` for 30-second countdown with persistence (depends on MissionProgress model)
  - Field: `Timer? _timer`
  - Method: `startTimer(String alarmId, Function() onTimeout, Function(int) onTick)` - Start 30s countdown
  - Method: `resetTimer()` - Cancel existing, restart at 30 seconds
  - Method: `cancelTimer()` - Stop countdown
  - Method: `Future<void> persistState(MissionProgress progress)` - Save to shared_preferences (FR-022 force-close resilience)
  - Method: `Future<MissionProgress?> restoreState(String alarmId)` - Load from shared_preferences on app restart
  - Use `shared_preferences` with key: `mission_progress_{alarmId}`
  - Calculate elapsed time on restore to check if timer expired during force-close (FR-023)
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/services/idle_timer_service.dart`

---

## Phase 3.4: State Providers (Riverpod - Depend on Models + Services)

- [ ] **T011 [P]** Create `missionDefinitionsProvider` (static list of available missions)
  - Use `Provider<List<Mission>>` (Riverpod)
  - Return list: `[PhotoMission()]` (Phase 1: only mirror photo)
  - Add TODO comment: "Future: Add VoiceMission(), ShakeMission()"
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/providers/mission_definitions_provider.dart`

- [ ] **T012 [P]** Create `MissionSelectionState` freezed model and `MissionStateNotifier` (depends on Mission, MissionConfiguration)
  - **MissionSelectionState** (freezed):
    - Fields: `selectedMission` (Mission?), `selectedConfig` (Map<String, dynamic>), `alarmId` (String?), `isLoading` (bool), `error` (String?)
  - **MissionStateNotifier** (StateNotifier):
    - Method: `selectMission(Mission mission)` - Set selected mission
    - Method: `updateConfig(String key, dynamic value)` - Update config map
    - Method: `Future<void> requestCameraPermission()` - Call CameraService, handle denial (FR-036)
    - Method: `Future<void> saveMissionToAlarm(String alarmId)` - Create MissionConfiguration, call alarmProvider.addMissionToAlarm
    - Method: `reset()` - Clear selection state
  - Create `StateNotifierProvider<MissionStateNotifier, MissionSelectionState>`
  - Inject `alarmProvider` via ref for saving missions
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/providers/mission_state_provider.dart`

- [ ] **T013** Create `MissionExecutionState` freezed model and `MissionExecutionNotifier` (depends on MissionProgress, IdleTimerService)
  - **MissionExecutionState** (freezed):
    - Fields: `status` (MissionState), `remainingSeconds` (int, default 30), `currentMission` (Mission?), `alarmId` (String?), `isDemo` (bool), `attempts` (List<MissionAttempt>), `lastResult` (MissionResult?), `error` (String?)
  - **MissionExecutionNotifier** (StateNotifier):
    - Inject `IdleTimerService` via constructor
    - Method: `startMission(Mission mission, String? alarmId, bool isDemo)` - Set state to executing, start idle timer, persist state
    - Method: `onInteraction(MissionInteraction type)` - Check `mission.isInteraction()`, reset timer if valid
    - Method: `Future<void> submitAttempt(MissionAttempt attempt)` - Call mission.validate(), update state
    - Method: `onTimeout()` - Set state to timedOut, persist, trigger navigation
    - Method: `completeMission(MissionResult result)` - Set state to completed, stop timer, trigger navigation
    - Method: `reset()` - Cancel timer, clear state
    - Method: `restoreStateIfExists(String alarmId)` - Call IdleTimerService.restoreState on app restart
  - Use IdleTimerService for timer logic (FR-027, FR-028)
  - Persist state changes to shared_preferences (FR-022)
  - Create `StateNotifierProvider<MissionExecutionNotifier, MissionExecutionState>`
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/providers/mission_execution_provider.dart`

---

## Phase 3.5: UI Widgets (Depend on Providers) - USER PRIORITY: Mission Selection FIRST

- [ ] **T014** Create `MissionSelectionPage` screen (grid layout, link to Missions button)
  - Use `ConsumerWidget` (Riverpod)
  - Watch `missionDefinitionsProvider` to get list of missions
  - Watch `missionStateProvider` for selection state
  - AppBar: title "Choose a Mission", back button
  - Body: `GridView.builder` with 2 columns (matching reference screenshots)
    - `SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.0, crossAxisSpacing: 16, mainAxisSpacing: 16)`
  - Grid items: `MissionCard` widget (forward reference, will create next)
  - OnTap mission card: call `ref.read(missionStateProvider.notifier).selectMission(mission)`, show bottom sheet
  - Use theme colors: `Theme.of(context).scaffoldBackgroundColor` (AppColors.surfaceA10), no hardcoded colors
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/screens/mission_selection_page.dart`

- [ ] **T015** Create `MissionCard` widget (reuse shared widget pattern)
  - Use `StatelessWidget`
  - Parameters: `Mission mission`, `VoidCallback onTap`
  - Build `Card` with:
    - Background color: `Theme.of(context).colorScheme.surface` (AppColors.surfaceA20)
    - InkWell for tap handling
    - Column children:
      - `Icon(mission.icon, size: 48, color: theme.colorScheme.primary)` (AppColors.primaryA10)
      - `SizedBox(height: 12)`
      - `Text(mission.name, style: theme.textTheme.titleLarge)` (white)
      - `Text(mission.description, style: theme.textTheme.bodyMedium)` (AppColors.surfaceA60)
  - Padding: 16px all sides
  - Border radius: 12px (matching theme CardTheme)
  - NO hardcoded colors - use theme only
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/widgets/mission_card.dart`

- [ ] **T016** Create `MissionDetailsSheet` bottom sheet modal (depends on MissionCard being visible)
  - Use `StatelessWidget`
  - Parameters: `Mission mission`
  - Use `showModalBottomSheet` (called from MissionSelectionPage)
  - Content:
    - Mission name (Text, theme.textTheme.titleLarge)
    - Mission description (Text, theme.textTheme.bodyMedium)
    - Configuration section:
      - Display `mission.configOptions` as radio buttons or dropdown
      - OnChange: call `ref.read(missionStateProvider.notifier).updateConfig(key, value)`
    - Example section (optional): "Nothing to configure" or show example based on mission type
    - Bottom buttons row:
      - "Try Out" button (ElevatedButton, theme colors): Request camera permission (FR-035), navigate to execution page if granted, else pop to mission selection (FR-036)
      - "Save" button (ElevatedButton, theme colors): Request camera permission (FR-035), save mission to alarm if granted, else pop to mission selection
  - Background: `Theme.of(context).colorScheme.surface` (AppColors.surfaceA20)
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/widgets/mission_details_sheet.dart`

- [ ] **T017** Create `MissionExecutionPage` screen (camera UI + progress bar)
  - Use `ConsumerStatefulWidget` (Riverpod, needs state for lifecycle)
  - Parameters: `Mission mission`, `String? alarmId`, `bool isDemo`
  - `initState()`: Call `ref.read(missionExecutionProvider.notifier).startMission(mission, alarmId, isDemo)`
  - Watch `missionExecutionProvider` for state updates
  - Listen to state changes (ref.listen):
    - If `state.status == MissionState.timedOut && !isDemo`: navigate to `/alarm/ringing/{alarmId}` (FR-029)
    - If `state.status == MissionState.completed && !isDemo`: navigate to `/missions/success?alarmId={alarmId}` (FR-033)
    - If `state.status == MissionState.completed && isDemo`: `Navigator.pop(context)`
  - Build:
    - `Scaffold` with no AppBar (full-screen)
    - Column children:
      - `LinearProgressIndicator(value: state.remainingSeconds / 30, color: theme.colorScheme.primary)` at top edge (FR-026)
      - `Expanded(child: mission.buildExecutionScreen(context))` - mission-specific UI
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/screens/mission_execution_page.dart`

- [ ] **T018** Create `PhotoMissionExecutionScreen` widget (camera preview + capture)
  - Use `StatefulWidget` with `CameraController`
  - Inject `CameraService` and `MissionExecutionProvider` via Riverpod
  - `initState()`: Initialize camera controller (front-facing camera for selfie/mirror)
  - Build:
    - `CameraPreview` (from camera plugin) - full screen
    - Floating action button: Camera capture icon (theme.colorScheme.primary)
      - OnPressed:
        - Call `cameraService.capturePhoto()`
        - Notify execution provider: `ref.read(missionExecutionProvider.notifier).onInteraction(MissionInteraction.cameraCapture)` to reset idle timer
        - Create `MissionAttempt` with photo path
        - Call `ref.read(missionExecutionProvider.notifier).submitAttempt(attempt)`
    - Retake button (if photo captured):
      - OnPressed: Clear photo, reopen camera, call `onInteraction(MissionInteraction.cameraRetake)`
    - Submit button (if photo captured):
      - OnPressed: Validate photo via provider (will always succeed in Phase 1)
  - Handle camera permission: Show error if not granted
  - Handle storage full: CameraService returns null, validator returns success with warning (FR-042)
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/screens/photo_mission_execution_screen.dart`

- [ ] **T019** Create `MissionSuccessPage` screen (completion confirmation)
  - Use `ConsumerWidget`
  - Parameters: `String alarmId` (from route query param)
  - Build:
    - `Scaffold` with no AppBar
    - Center content:
      - Success icon (checkmark, size: 100, color: AppColors.success)
      - Text "Mission Complete!" (theme.textTheme.titleLarge)
      - Text "Alarm dismissed" (theme.textTheme.bodyMedium)
      - Show warning if storage was full (check missionExecutionProvider.lastResult.message)
    - "Done" button (ElevatedButton, theme colors):
      - OnPressed: `context.go('/')` - return to home (FR-034)
  - Disable back button (WillPopScope return false)
  - Use theme colors, no hardcoded values
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/missions/screens/mission_success_page.dart`

---

## Phase 3.6: Navigation Integration (go_router)

- [ ] **T020** Add mission routes to go_router configuration
  - Locate existing go_router setup file (likely `lib/app/router.dart` or similar)
  - Add routes:
    - `GoRoute(path: '/missions', name: 'missions', builder: (context, state) => MissionSelectionPage(alarmId: state.uri.queryParameters['alarmId']))`
    - `GoRoute(path: '/missions/execute', name: 'missionExecution', builder: (context, state) { final extra = state.extra as Map; return MissionExecutionPage(mission: extra['mission'], alarmId: extra['alarmId'], isDemo: extra['isDemo']); })`
    - `GoRoute(path: '/missions/success', name: 'missionSuccess', builder: (context, state) => MissionSuccessPage(alarmId: state.uri.queryParameters['alarmId']!))`
  - Verify existing `/alarm/ringing/:alarmId` route exists (for timeout navigation)
  - **File**: Existing go_router configuration file (find with `Glob` or check plan.md)

- [ ] **T021** Link existing Missions button to `/missions` route
  - Locate existing Missions button widget (search codebase for "Missions" button or check home screen)
  - Update `onPressed` handler: `context.go('/missions')`
  - If Missions button doesn't exist yet, create it on home screen:
    - `ElevatedButton(onPressed: () => context.go('/missions'), child: Text('Missions'))`
  - **File**: Existing home screen or navigation widget (identify via codebase search)

---

## Phase 3.7: Alarm Model Extension

- [ ] **T022** Extend `Alarm` model to support mission configuration
  - Locate `lib/features/alarm/models/alarm.dart`
  - Add field: `MissionConfiguration? missionConfig` (nullable, default null per FR-011)
  - Add field: `bool dndOverride` (default true per FR-015 clarification)
  - Update `fromJson` and `toJson` methods to handle new fields
  - Ensure backward compatibility: existing alarms without missionConfig load as null (valid)
  - If using freezed: Add fields to @freezed model, run build_runner
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/alarm/models/alarm.dart`

- [ ] **T023** Add mission management methods to `alarmProvider` (AlarmNotifier)
  - Locate existing `alarmProvider` (likely in `lib/features/alarm/providers/`)
  - Add method: `void addMissionToAlarm(String alarmId, MissionConfiguration config)` (FR-013)
    - Find alarm by ID, update `missionConfig` field, persist to shared_preferences
  - Add method: `void removeMissionFromAlarm(String alarmId)` (FR-013)
    - Find alarm by ID, set `missionConfig` to null, persist
  - Add method: `void updateDndOverride(String alarmId, bool override)` (FR-015)
    - Find alarm by ID, update `dndOverride` field, persist
  - **File**: Existing alarm provider file (find with `Glob` or check plan.md)

---

## Phase 3.8: Alarm Ringing Page Integration

- [ ] **T024** Update Alarm Ringing page to show "Start Mission" button when mission assigned
  - Locate existing `AlarmRingingPage` (likely in `lib/features/alarm/screens/`)
  - Read alarm from alarmProvider by ID
  - Conditional button display:
    - If `alarm.missionConfig != null`: Show "Start Mission" button (FR-018)
      - OnPressed: `context.go('/missions/execute', extra: {'mission': alarm.missionConfig!.mission, 'alarmId': alarm.id, 'isDemo': false})`
    - If `alarm.missionConfig == null`: Show "Cancel Alarm" button (FR-019)
      - OnPressed: Stop alarm, dismiss page
  - Disable back button (WillPopScope)
  - **File**: Existing alarm ringing page (find with `Glob`)

---

## Phase 3.9: Polish & Finalization

- [ ] **T025 [P]** Run `flutter pub run build_runner build --delete-conflicting-outputs`
  - Generate freezed and json_serializable code for all models
  - Resolve any code generation errors
  - **Command**: `flutter pub run build_runner build --delete-conflicting-outputs`

- [ ] **T026 [P]** Run `flutter analyze` and fix all issues
  - Address linting warnings
  - Fix unused imports
  - Verify no hardcoded colors (search for `Color(0x`)
  - **Command**: `flutter analyze`

- [ ] **T027 [P]** Update CLAUDE.md or project documentation
  - Document mission feature architecture
  - Add usage examples (how to add a mission to an alarm)
  - Note Phase 1 limitations (only photo mission, validation stubbed)
  - **File**: `/Users/charles.yeh/Documents/Charles/Apps/willup/CLAUDE.md`

- [ ] **T028** Manual validation using quickstart.md scenarios
  - Run Scenario 1: Add Mirror Photo Mission to Alarm (Happy Path)
  - Run Scenario 2: Camera Permission Denied
  - Run Scenario 8: Mission Selection Grid Layout (UI Validation)
  - Verify theme compliance (no hardcoded colors)
  - **Reference**: `/Users/charles.yeh/Documents/Charles/Apps/willup/specs/001-alarm-missions-phase/quickstart.md`

---

## Dependencies

**Parallelizable Groups** (can run together):
- **Group 1** (Models): T003, T004, T005, T006, T007 - All different files
- **Group 2** (Services): T008, T009 - Different files (T010 depends on T005)
- **Group 3** (Providers): T011, T012 - Different files (T013 depends on T010)
- **Group 4** (Polish): T025, T026, T027 - Different operations

**Sequential Dependencies**:
- T001 (dependencies) → T002 (directories) → T003-T007 (models)
- T005 (MissionProgress) → T010 (IdleTimerService)
- T006, T007 (Mission classes) → T012 (MissionStateNotifier)
- T010 (IdleTimerService) → T013 (MissionExecutionNotifier)
- T003-T007 (models) → T008-T010 (services)
- T008-T010 (services) → T011-T013 (providers)
- T011-T013 (providers) → T014-T019 (UI widgets)
- T014 (MissionSelectionPage) → T015 (MissionCard) → T016 (DetailsSheet)
- T017 (MissionExecutionPage) → T018 (PhotoExecutionScreen)
- T001-T024 (implementation) → T025-T028 (polish)
- T022 (Alarm model) before T023 (alarmProvider methods)

**Critical Path** (must complete in order):
1. T001-T002 (setup)
2. T003-T007 (models) - can parallelize
3. T008-T010 (services) - T010 after T005
4. T011-T013 (providers) - T013 after T010
5. T014 (MissionSelectionPage) - **USER PRIORITY FIRST**
6. T015-T019 (remaining UI)
7. T020-T024 (integration)
8. T025-T028 (polish)

---

## Parallel Execution Examples

### Example 1: Parallelize Model Creation (T003-T007)
```
All these tasks create different files, no dependencies between them:

Task T003: Create mission enums in models/mission_enums.dart
Task T004: Create MissionConfiguration freezed model
Task T005: Create MissionProgress freezed model
Task T006: Create Mission abstract class
Task T007: Create PhotoMission implementation
```

### Example 2: Parallelize Services (T008, T009)
```
These services are independent (T010 depends on T005, so run separately):

Task T008: Create CameraService in services/camera_service.dart
Task T009: Create MissionValidator service (stubbed)
```

### Example 3: Parallelize Polish Tasks (T025-T027)
```
Final cleanup tasks that don't conflict:

Task T025: Run build_runner for code generation
Task T026: Run flutter analyze and fix issues
Task T027: Update CLAUDE.md documentation
```

---

## Notes

- **[P] tasks** = different files, no dependencies, safe to parallelize
- **User priority**: T014 (Mission Selection Page) comes first for easier testing
- **No tests**: Per user requirement "remove all tests in the plan"
- **Theme compliance**: All UI tasks MUST use `Theme.of(context)`, NO hardcoded colors
- **Shared widgets**: Reuse patterns from `lib/shared/widgets/option_card.dart`, `settings_card.dart`
- **Reference screenshots**: Mission grid layout with icon + title + description per card
- **Force-close resilience**: IdleTimerService persists state to shared_preferences (FR-022)
- **Stubbed validation**: PhotoMission.validate() always succeeds in Phase 1 (FR-039)
- **Storage handling**: Photo capture failure treated as success with warning (FR-042)

---

## Task Generation Rules Applied

1. **From Data Model** (data-model.md):
   - 10 entities → 5 model creation tasks (T003-T007) marked [P]
   - Relationships → service layer tasks (T008-T010)

2. **From Contracts** (navigation_contract.md, state_provider_contract.md):
   - 5 routes → 1 navigation integration task (T020)
   - 4 providers → 3 provider tasks (T011-T013)
   - State provider logic → idle timer service (T010)

3. **From User Stories** (quickstart.md):
   - 10 scenarios → 1 manual validation task (T028)
   - UI validation scenarios → UI tasks with theme compliance notes

4. **From Research** (research.md):
   - Strategy Pattern decision → Mission abstract class (T006)
   - WorkManager persistence → IdleTimerService (T010)
   - Shared widget reuse → MissionCard implementation (T015)

5. **Ordering**:
   - Setup (T001-T002) → Models (T003-T007) → Services (T008-T010) → Providers (T011-T013) → UI (T014-T019) → Integration (T020-T024) → Polish (T025-T028)
   - **User priority override**: Mission Selection Page (T014) highlighted for first testing

---

## Validation Checklist

- [x] All entities from data-model.md have model tasks (10 entities → T003-T007)
- [x] All providers from state_provider_contract.md have tasks (4 providers → T011-T013)
- [x] All routes from navigation_contract.md covered (T020)
- [x] Parallel tasks truly independent (verified file paths)
- [x] Each task specifies exact file path
- [x] No task modifies same file as another [P] task
- [x] User priority applied (Mission Selection Page T014 comes before other UI)
- [x] No test tasks (per user requirement)
- [x] Theme compliance noted in all UI tasks
- [x] Shared widget reuse specified (T015, T016)

---

**Total Tasks**: 28 implementation tasks (no tests)
**Estimated Parallelizable**: 12 tasks marked [P]
**Critical Path Length**: ~22 sequential tasks (with parallelization)

**Ready for implementation!** Start with T001-T002 (setup), then proceed through phases. Prioritize T014 (Mission Selection Page) for early UI testing per user requirement.
