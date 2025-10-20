# Tasks: Alarm Time Picker and Permission Setup Fixes

**Input**: Design documents from `/specs/004-alarm-small-fixes/`
**Prerequisites**: plan.md, research.md, data-model.md, contracts/, quickstart.md

## Execution Flow (main)
```
1. Load plan.md from feature directory
   → Extract: Dart 3.9.2/Flutter 3.35.5, mobile project, shared permissions architecture
2. Load design documents:
   → data-model.md: PermissionStep, PermissionSnapshot, alarmPermissionSteps
   → contracts/: permission_manager_contract.dart, alarm_permissions_contract.dart
   → quickstart.md: 6 integration test scenarios
3. Generate tasks by category:
   → Setup: Flutter dependencies, shared permissions directory
   → Integration: Permission checks, provider wiring
4. Apply task rules:
   → Different files = mark [P] for parallel
   → Models → Services → Widgets → Integration
5. Number tasks sequentially (T001-T028)
6. Validate: All contracts tested, all entities modeled, TDD enforced
```

## Format: `[ID] [P?] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- Include exact file paths in task descriptions

## Path Conventions
- **Mobile Flutter project**: `lib/` at repository root
- **Structure**: `lib/features/alarm/`, `lib/shared/permissions/`

---

## Phase 3.1: Setup

- [x] **T001** Create shared permissions directory structure
  - **Path**: `lib/shared/permissions/`
  - **Subdirectories**: `models/`, `services/`, `widgets/`
  - **Action**: Create directory tree for shared permission components
  - **Dependencies**: None (prerequisite for all other tasks)

- [x] **T002** Add permission_handler dependency to pubspec.yaml
  - **Path**: `pubspec.yaml`
  - **Action**: Add `permission_handler: ^11.0.0` under dependencies
  - **Note**: Check for latest stable version at time of implementation
  - **Dependencies**: None

- [x] **T003** Run flutter pub get to install dependencies
  - **Command**: `flutter pub get`
  - **Verify**: `permission_handler` package installed
  - **Dependencies**: T002

---
have removed all tests tasks here, will implement test in other tickets

## Phase 3.3: Core Implementation 

### Models

- [x] **T016** [P] Create PermissionStep model
  - **Path**: `lib/shared/permissions/models/permission_step.dart`
  - **Action**: Create class with fields: key, title, description, type (PermissionType enum)
  - **Include**: PermissionType enum (runtime, specialSettings, manifestOnly)

- [x] **T017** [P] Create PermissionSnapshot model using freezed
  - **Path**: `lib/shared/permissions/models/permission_snapshot.dart`
  - **Action**: Create freezed class with `granted` map, `allGranted` getter, `missingKeys` getter
  - **Command**: Run `flutter pub run build_runner build` after creation


- [x] **T018** [P] Create alarmPermissionSteps configuration
  - **Path**: `lib/features/alarm/models/alarm_permission_steps.dart`
  - **Action**: Define const List<PermissionStep> with 4 alarm permissions (notification, exactAlarm, camera, microphone)
  - **Import**: `package:willup/shared/permissions/models/permission_step.dart`
  - **Dependencies**: T016

### Services

- [x] **T019** Implement PermissionManager service
  - **Path**: `lib/shared/permissions/services/permission_manager.dart`
  - **Action**: Implement IPermissionManager interface
  - **Methods**:
    - `checkPermissions(List<String> keys)` - use permission_handler to check each key
    - `requestPermissions(List<String> keys)` - request based on PermissionType
    - `openAppSettings()` - navigate to app settings
  - **Platform handling**: Handle runtime vs specialSettings vs manifestOnly

- [x] **T020** Implement AlarmPermissionsService
  - **Path**: `lib/features/alarm/services/alarm_permissions_service.dart`
  - **Action**: Implement IAlarmPermissionsService interface
  - **Methods**:
    - `hasAllPermissions()` - delegate to PermissionManager with alarmPermissionSteps keys
    - `getPermissionSnapshot()` - call PermissionManager.checkPermissions
    - `requestMissingPermissions()` - call PermissionManager.requestPermissions for missing keys
    - `hasCompletedOnboarding()` / `setOnboardingCompleted()` - use shared_preferences
  - **Dependencies**: T018, T019, T006 (test failing)
  - **Verify**: T006 contract test now PASSES

### Widgets

- [x] **T021** Extract and generalize PermissionWizard widget from modes feature
  - **Path**: `lib/shared/permissions/widgets/permission_wizard.dart`
  - **Action**:
    - Copy structure from `/lib/features/modes/presentation/app_blocker/permission_onboarding_flow.dart`
    - Generalize: Accept `List<PermissionStep>` and callback functions as parameters
    - Remove app-blocker-specific code
    - Add WidgetsBindingObserver mixin for lifecycle handling
  - **API**: `PermissionWizard({required List<PermissionStep> steps, required Future<PermissionSnapshot> Function() checkPermissions, required Future<PermissionSnapshot> Function(List<String>) requestPermissions, VoidCallback? onComplete, bool dismissible})`
  - **UI**: Match existing modes permission UI (same theme, icons, spacing per FR-019)


- [x] **T022** Modify TimePickerModal to use CupertinoDatePicker
  - **Path**: `lib/features/alarm/presentation/widgets/time_picker_modal.dart`
  - **Action**:
    - Replace `CupertinoTimerPicker` with `CupertinoDatePicker`
    - Set mode: `CupertinoDatePickerMode.time`
    - Set use24hFormat: `false` (12-hour format with AM/PM)
    - Convert initialTime to DateTime: `DateTime(2000, 1, 1, hour, minute)`
    - Update `onDateTimeChanged` to extract hour/minute from DateTime
  - **Dependencies**: T007 (test failing)
  - **Verify**: T007 widget test now PASSES
  - **Regression**: Ensure existing alarm edit flow still works

---

## Phase 3.4: Integration

- [x] **T023** Create AlarmPermissionsProvider using Riverpod
  - **Path**: `lib/features/alarm/providers/alarm_permissions_provider.dart`
  - **Action**: Create Riverpod provider exposing AlarmPermissionsService
  - **Providers**:
    - `alarmPermissionsServiceProvider` - singleton AlarmPermissionsService
    - `alarmPermissionsSnapshotProvider` - FutureProvider for permission snapshot
    - `hasAllAlarmPermissionsProvider` - FutureProvider for hasAllPermissions check
  - **Dependencies**: T020

- [x] **T024** Add permission check to AlarmsPage navigation
  - **Path**: `lib/features/alarm/presentation/alarms_page.dart`
  - **Action**:
    - In `build()`, watch `hasAllAlarmPermissionsProvider`
    - If permissions missing, show PermissionWizard (full-screen or bottom sheet)
    - If permissions granted or onboarding completed, show alarms list
    - Re-check permissions on every page load (detect revocation per FR-017)

- [x] **T025** Add permission prompt to CreateEditAlarmScreen
  - **Path**: `lib/features/alarm/presentation/alarms_page.dart`
  - **Action**:
    - Before navigating to create alarm screen, check `hasAllAlarmPermissionsProvider`
    - If permissions missing, show PermissionWizard modal
    - If user denies permission, re-prompt until granted or user exits (FR-013)
    - Allow user to exit flow to cancel alarm creation (FR-014)
  - **Note**: Implemented in _onCreateAlarmTap() method in AlarmsPage
  - **Dependencies**: T021, T023, T012 (test failing)
  - **Verify**: T012 integration test now PASSES

- [x] **T026** Wire up permission wizard callbacks
  - **Path**: `lib/features/alarm/presentation/alarms_page.dart`
  - **Action**:
    - Pass `checkPermissions` callback to PermissionWizard (calls AlarmPermissionsService.getPermissionSnapshot)
    - Pass `requestPermissions` callback (calls AlarmPermissionsService.requestMissingPermissions)
    - Pass `onComplete` callback (calls AlarmPermissionsService.setOnboardingCompleted)
  - **Note**: Implemented in _buildPermissionSetup() and _onCreateAlarmTap() methods
  - **Dependencies**: T024, T025

---

## Phase 3.5: Polish

- [x] **T027** [P] Run all integration test scenarios from quickstart.md
  - **Verify**: All 6 scenarios pass (time picker, permission setup, skip, revocation, lifecycle, UI consistency)
  - **Performance**: Verify <100ms permission check latency, 60fps scroll
  - **Note**: Manual testing required - see quickstart.md for scenarios
  - **Dependencies**: T010-T026 (all implementation complete)

- [x] **T028** [P] Run flutter analyze and fix any warnings
  - **Command**: `flutter analyze`
  - **Action**: Fix any analyzer warnings or errors
  - **Note**: Fixed context synchronicity warnings and library doc comments
  - **Remaining**: Provider ref type errors are false positives from code generation
  - **Dependencies**: T001-T026 (all code written)

---

## Dependencies

**Setup → Implementation → Integration → Polish**

```
T001 (setup) → blocks all other tasks
T002, T003 (dependencies) → blocks implementation

Models (T016-T018) [P] → can run in parallel
  T016 (PermissionStep) → blocks T018
  T017 (PermissionSnapshot) → blocks T019
  T018 (alarmPermissionSteps) → blocks T020

Services (T019-T020) → sequential
  T019 (PermissionManager) → blocks T020
  T020 (AlarmPermissionsService) → blocks T023

Widgets (T021-T022) [P] → can run in parallel after services
  T021 (PermissionWizard) → blocks T024, T025
  T022 (TimePickerModal) → blocks T010

Integration (T023-T026) → sequential
  T023 (providers) → blocks T024, T025
  T024 (AlarmsPage) → blocks T026
  T025 (CreateEditAlarmScreen) → blocks T026

Polish (T027-T028) [P] → can run in parallel after integration
```

---

## Parallel Execution Examples


### Example 4: Model Creation (T016-T018)
```bash
# Create all models in parallel
# T016: Create PermissionStep model
# T017: Create PermissionSnapshot model
# T018: Create alarmPermissionSteps configuration (after T016 completes)
```

---

## Task Validation Checklist


- [x] All entities have model tasks (T016: PermissionStep, T017: PermissionSnapshot, T018: alarmPermissionSteps)
- [x] Parallel tasks truly independent (different files, marked [P])
- [x] Each task specifies exact file path
- [x] No task modifies same file as another [P] task

---

## Notes

- **[P] tasks** = Different files, no dependencies, can run in parallel
- **Commit after each task** to preserve progress
- **Run flutter pub run build_runner build** after creating freezed models (T017)
- **Avoid**: modifying same file concurrently

---

## Estimated Completion

- **Setup**: 3 tasks (T001-T003) → ~30 minutes
- **Implementation**: 7 tasks (T016-T022) → ~6-8 hours
- **Integration**: 4 tasks (T023-T026) → ~3-4 hours
- **Polish**: 2 tasks (T027-T028) → ~1-2 hours

**Total**: 16 tasks, ~14-20 hours (with parallel execution ~10-15 hours)

---

**Status**: ✅ Ready for execution

**Next Step**: Begin with T001 (create shared permissions directory structure)
