
# Implementation Plan: Alarm Time Picker and Permission Setup Fixes

**Branch**: `004-alarm-small-fixes` | **Date**: 2025-10-20 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/004-alarm-small-fixes/spec.md`

## Execution Flow (/plan command scope)
```
1. Load feature spec from Input path
   → If not found: ERROR "No feature spec at {path}"
2. Fill Technical Context (scan for NEEDS CLARIFICATION)
   → Detect Project Type from file system structure or context (web=frontend+backend, mobile=app+api)
   → Set Structure Decision based on project type
3. Fill the Constitution Check section based on the content of the constitution document.
4. Evaluate Constitution Check section below
   → If violations exist: Document in Complexity Tracking
   → If no justification possible: ERROR "Simplify approach first"
   → Update Progress Tracking: Initial Constitution Check
5. Execute Phase 0 → research.md
   → If NEEDS CLARIFICATION remain: ERROR "Resolve unknowns"
6. Execute Phase 1 → contracts, data-model.md, quickstart.md, agent-specific template file (e.g., `CLAUDE.md` for Claude Code, `.github/copilot-instructions.md` for GitHub Copilot, `GEMINI.md` for Gemini CLI, `QWEN.md` for Qwen Code, or `AGENTS.md` for all other agents).
7. Re-evaluate Constitution Check section
   → If new violations: Refactor design, return to Phase 1
   → Update Progress Tracking: Post-Design Constitution Check
8. Plan Phase 2 → Describe task generation approach (DO NOT create tasks.md)
9. STOP - Ready for /tasks command
```

**IMPORTANT**: The /plan command STOPS at step 8. Phases 2-4 are executed by other commands:
- Phase 2: /tasks command creates tasks.md
- Phase 3-4: Implementation execution (manual or via tools)

## Summary

This feature addresses two critical issues in the alarm system:

1. **Time Picker Infinite Scroll Fix**: Currently, when creating a new alarm with the default time of 8:00 AM, the CupertinoTimerPicker has limited scroll range in one direction. The fix will switch to a proper time picker that allows infinite bidirectional scrolling for both hour and minute selection.

2. **Alarm Permission Setup Flow**: Implements a comprehensive permission onboarding system for alarm-related permissions (notifications, exact alarms, wake lock, full screen intent, vibration, system alert window, camera, microphone). The flow will follow the existing modes permission pattern, be reusable for future app onboarding, and allow users to skip initially but prompt when attempting to create alarms.

**Technical Approach**:
- Extract and generalize the permission flow UI from modes feature into a shared component in `lib/shared/`
- Create alarm-specific permission steps configuration
- Replace CupertinoTimerPicker with CupertinoDatePicker in 12-hour mode for proper infinite scrolling
- Implement permission checking at alarms page entry and alarm creation trigger points

## Technical Context

**Language/Version**: Dart 3.9.2 / Flutter 3.35.5 (stable channel)
**Primary Dependencies**:
- `cupertino_icons` - iOS-style widgets (CupertinoDatePicker for time selection)
- `permission_handler` - Runtime permission handling
- `riverpod` / `hooks_riverpod` - State management for permission state
- Existing: `freezed`, `json_serializable` for models

**Storage**: Local preferences via `shared_preferences` (permission onboarding state tracking)
**Testing**: Flutter widget tests, unit tests for permission logic
**Target Platform**: iOS 15+ and Android (mobile)
**Project Type**: Mobile (Flutter app with platform channels)
**Performance Goals**: 60 fps UI, <100ms permission check latency
**Constraints**:
- Permission setup UI must match existing modes permission flow visually
- Must support lifecycle events (app resume after settings navigation)
- Must be reusable for future onboarding without breaking changes

**Scale/Scope**:
- 8 alarm-specific permissions to manage
- 2 UI components (time picker modal, permission wizard)
- 1 shared permission flow component to extract

**User-Provided Implementation Details**:
- Follow the pattern established in `/lib/features/modes/presentation/app_blocker/permission_steps.dart`
- Make permission setup a shared feature for reuse in app onboarding (future requirement)
- UI consistency: match the permission_steps visual design for alarm permissions

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### I. Feature-First Architecture
- [x] Feature organized in `lib/features/alarm/` structure (existing)
- [x] Shared permission components will be extracted to `lib/shared/permissions/` for reusability
- [x] Cross-feature dependencies minimal: only shared permission UI components
- [x] Feature is independently testable (widget tests for time picker, permission flow)

### II. Mission-Based Control Flow (if alarm/mission related)
- [N/A] Alarm pause/resume behavior (not changed by this feature)
- [N/A] Mission completion (not changed by this feature)
- [N/A] Inactivity detection (not changed by this feature)
- [N/A] Mission validation (not changed by this feature)
- [N/A] Mission progress persistence (not changed by this feature)

**Note**: This feature only addresses time picker UX and permission setup, does not modify mission flow.

### III. Test-First Development
- [x] Test strategy defined: Widget tests for time picker infinite scroll, widget tests for permission UI, unit tests for permission state logic
- [x] Tests will be written before implementation (TDD approach)
- [x] Target ≥70% code coverage for permission logic and state management

### IV. Platform-Native Integration (if using native features)
- [x] Permission handling uses `permission_handler` Flutter package
- [x] Platform-specific permissions: POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM (Android 12+), WAKE_LOCK, USE_FULL_SCREEN_INTENT, VIBRATE, SYSTEM_ALERT_WINDOW, CAMERA, RECORD_AUDIO
- [x] Permission handling strategy: Check on alarms page load, prompt on alarm creation if missing, allow skip with re-prompt
- [x] Platform code already isolated in android/ios directories (AndroidManifest.xml declares permissions)

### V. MVP Simplicity & Future-Proofing
- [x] No AI services involved in this feature
- [x] No scope creep: only fixing time picker and adding permission flow
- [x] Architecture supports future reuse: shared permission components for onboarding
- [x] Complexity justified: extracting shared components reduces duplication

### VI. Modes System Architecture
- [N/A] Not related to modes system

## Project Structure

### Documentation (this feature)
```
specs/004-alarm-small-fixes/
├── plan.md              # This file (/plan command output)
├── research.md          # Phase 0 output (/plan command)
├── data-model.md        # Phase 1 output (/plan command)
├── quickstart.md        # Phase 1 output (/plan command)
├── contracts/           # Phase 1 output (/plan command)
└── tasks.md             # Phase 2 output (/tasks command - NOT created by /plan)
```

### Source Code (repository root)

```
lib/
├── features/
│   └── alarm/
│       ├── models/
│       │   └── time_local.dart (existing)
│       ├── presentation/
│       │   ├── alarms_page.dart (existing - will add permission check)
│       │   ├── create_edit_alarm_screen.dart (existing - will add permission check)
│       │   └── widgets/
│       │       └── time_picker_modal.dart (existing - will be modified)
│       ├── providers/
│       │   └── alarm_permissions_provider.dart (NEW)
│       └── services/
│           └── alarm_permissions_service.dart (NEW)
├── shared/
│   └── permissions/
│       ├── models/
│       │   ├── permission_step.dart (NEW - extracted from modes)
│       │   └── permission_snapshot.dart (NEW - generalized version)
│       ├── widgets/
│       │   └── permission_wizard.dart (NEW - extracted and generalized from modes)
│       └── services/
│           └── permission_manager.dart (NEW - abstraction layer)
└── app/
    └── theme/ (existing - will be used for consistent styling)

android/
└── app/src/main/AndroidManifest.xml (existing - already has permission declarations)

test/
├── features/alarm/
│   ├── widgets/time_picker_modal_test.dart (NEW)
│   └── services/alarm_permissions_service_test.dart (NEW)
└── shared/permissions/
    └── widgets/permission_wizard_test.dart (NEW)
```

**Structure Decision**: Mobile application structure selected. This is a Flutter mobile app with feature-first organization. The solution extracts reusable permission components into `lib/shared/permissions/` to support both the current alarm permission needs and future app onboarding requirements, following constitutional principle I (Feature-First Architecture) while enabling code reuse.

## Phase 0: Outline & Research

**Unknowns to Research**:

1. **CupertinoDatePicker vs CupertinoTimerPicker behavior**
   - Research: Difference between CupertinoTimerPicker (timer duration) and CupertinoDatePicker in time mode
   - Why: Current implementation uses TimerPicker which creates scroll limitations; need to validate DatePicker provides infinite scroll
   - Decision needed: Confirm CupertinoDatePicker.time mode allows infinite bidirectional scrolling

2. **Permission handling patterns in Flutter**
   - Research: Best practices for permission_handler package with lifecycle management
   - Why: Need to handle app resume after navigating to system settings
   - Decision needed: How to detect permission grants when user returns from settings

3. **Shared component extraction patterns**
   - Research: Best practices for extracting feature-specific components to shared modules while maintaining backward compatibility
   - Why: Need to generalize modes permission flow without breaking existing modes feature
   - Decision needed: API surface for shared PermissionWizard component

4. **Platform-specific permission behaviors**
   - Research: Android 12+ SCHEDULE_EXACT_ALARM special permission flow, iOS notification permission prompt behavior
   - Why: Different platforms have different permission request UX and timing constraints
   - Decision needed: How to handle platform-specific permission edge cases

**Research Tasks**:

```markdown
## Research Task 1: Time Picker Widget Analysis
**Question**: What's the difference between CupertinoTimerPicker and CupertinoDatePicker for time selection, and which provides infinite scroll?

**Findings**:
- CupertinoTimerPicker: Used for selecting durations (countdown timers), displays "X hours Y min", limited range based on initial duration
- CupertinoDatePicker (mode: time): Used for selecting clock times, displays 12/24-hour format with AM/PM, infinite scroll by design
- Current bug root cause: TimerPicker initialTimerDuration creates bounded scroll range

**Decision**: Replace CupertinoTimerPicker with CupertinoDatePicker in `CupertinoDatePickerMode.time` mode with 12-hour format (use12hFormat: true)

**Rationale**: DatePicker.time mode is designed for alarm/time selection with infinite scroll, while TimerPicker is for countdown durations.

---

## Research Task 2: Permission Lifecycle Handling
**Question**: How to detect permission state changes when app resumes from system settings?

**Findings**:
- WidgetsBindingObserver.didChangeAppLifecycleState detects app resume
- On AppLifecycleState.resumed, re-check permissions via permission_handler
- Existing modes implementation already demonstrates this pattern in `permission_onboarding_flow.dart:73-77`

**Decision**: Use WidgetsBindingObserver mixin with didChangeAppLifecycleState to refresh permission snapshot on app resume

**Rationale**: This is the established pattern in the codebase (modes feature) and reliably detects settings navigation completion.

---

## Research Task 3: Shared Component Extraction
**Question**: How to extract modes permission UI to shared module without breaking existing modes feature?

**Findings**:
- Current modes permission components are tightly coupled to app blocker domain (PermissionSnapshot, AppBlockerSessionManager)
- Extraction approach: Create generic PermissionWizard widget accepting List<PermissionStep> and callback functions
- Existing modes code can be refactored to use new shared widget with app-blocker-specific configuration

**Decision**:
1. Extract PermissionStep model to `lib/shared/permissions/models/permission_step.dart`
2. Create generic PermissionWizard in `lib/shared/permissions/widgets/permission_wizard.dart`
3. Modes feature uses PermissionWizard with appBlockerPermissionSteps
4. Alarms feature uses PermissionWizard with alarmPermissionSteps

**Rationale**: Dependency inversion - wizard depends on abstract PermissionStep, not concrete app blocker or alarm types.

---

## Research Task 4: Platform Permission Behaviors
**Question**: What are platform-specific considerations for alarm permissions?

**Findings**:
- Android 12+ (API 31): SCHEDULE_EXACT_ALARM requires special settings intent (ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
- Android 13+ (API 33): POST_NOTIFICATIONS is runtime permission, must request explicitly
- iOS: Camera/microphone permissions show system dialog on first request, subsequent denials require settings navigation
- SYSTEM_ALERT_WINDOW (Android): Requires ACTION_MANAGE_OVERLAY_PERMISSION intent

**Decision**:
- Group permissions by request method: runtime (permission_handler), special settings (custom intents)
- PermissionStep includes platform-specific handling metadata
- PermissionManager service abstracts platform differences

**Rationale**: Platform differences are inevitable; abstracting them in a service layer keeps UI code clean.
```

**Output**: research.md documenting decisions above

## Phase 1: Design & Contracts

*Prerequisites: research.md complete*

### 1. Data Model (`data-model.md`)

**Entities**:

```dart
// lib/shared/permissions/models/permission_step.dart
class PermissionStep {
  final String key;           // Unique identifier (e.g., 'notification', 'camera')
  final String title;         // Display title
  final String description;   // Why this permission is needed
  final PermissionType type;  // runtime | specialSettings | alreadyGranted
}

enum PermissionType {
  runtime,          // Standard permission_handler flow
  specialSettings,  // Requires custom settings intent (SCHEDULE_EXACT_ALARM, SYSTEM_ALERT_WINDOW)
  alreadyGranted,   // Manifest permission, no runtime request needed
}

// lib/shared/permissions/models/permission_snapshot.dart
class PermissionSnapshot {
  final Map<String, bool> granted;  // key -> granted status

  bool get allGranted => !granted.values.contains(false);
  List<String> get missingKeys => granted.entries
      .where((e) => !e.value)
      .map((e) => e.key)
      .toList();
}

// lib/features/alarm/models/alarm_permissions.dart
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
  // WAKE_LOCK, USE_FULL_SCREEN_INTENT, VIBRATE, DISABLE_KEYGUARD are manifest permissions
  // SYSTEM_ALERT_WINDOW requires special settings flow on Android
];
```

**Validation Rules**:
- Permission keys must be unique within a permission set
- PermissionSnapshot must track all keys from associated permission steps
- Permission state must be refreshed on app lifecycle resume

**State Transitions**:
```
Permission Flow States:
┌─────────────────┐
│ Not Checked     │
└────────┬────────┘
         │
         ▼
┌─────────────────┐     ┌──────────────────┐
│ Checking        │────▶│ All Granted      │──▶ Bypass permission screen
└────────┬────────┘     └──────────────────┘
         │
         ▼
┌─────────────────┐     ┌──────────────────┐
│ Some Missing    │────▶│ Requesting       │
└────────┬────────┘     └────────┬─────────┘
         │                       │
         │◀──────────────────────┘
         │                (App resumes from settings)
         ▼
┌─────────────────┐
│ Skipped         │──▶ Show permission screen on alarm creation attempt
└─────────────────┘
```

### 2. API Contracts (`contracts/`)

Since this is a UI-focused feature with no backend API, contracts define the service layer interfaces:

```dart
// contracts/permission_manager_contract.dart
abstract class IPermissionManager {
  /// Check current status of permissions by keys
  Future<PermissionSnapshot> checkPermissions(List<String> keys);

  /// Request permissions and navigate to settings if needed
  /// Returns updated snapshot after user interaction
  Future<PermissionSnapshot> requestPermissions(List<String> keys);

  /// Navigate to app settings (fallback for denied permissions)
  Future<void> openAppSettings();
}

// contracts/alarm_permissions_contract.dart
abstract class IAlarmPermissionsService {
  /// Check if all alarm permissions are granted
  Future<bool> hasAllPermissions();

  /// Get current permission snapshot for alarms
  Future<PermissionSnapshot> getPermissionSnapshot();

  /// Request missing alarm permissions
  Future<PermissionSnapshot> requestMissingPermissions();

  /// Check if user has completed permission onboarding
  Future<bool> hasCompletedOnboarding();

  /// Mark permission onboarding as completed
  Future<void> setOnboardingCompleted();
}
```

### 3. Contract Tests

```dart
// test/contracts/permission_manager_test.dart
void main() {
  group('IPermissionManager contract', () {
    test('checkPermissions returns snapshot with all requested keys', () async {
      // ARRANGE
      final manager = MockPermissionManager();
      final keys = ['notification', 'camera'];

      // ACT
      final snapshot = await manager.checkPermissions(keys);

      // ASSERT
      expect(snapshot.granted.keys, containsAll(keys));
    });

    test('requestPermissions updates snapshot after grant', () async {
      // ARRANGE
      final manager = MockPermissionManager();
      final keys = ['notification'];

      // ACT
      final before = await manager.checkPermissions(keys);
      final after = await manager.requestPermissions(keys);

      // ASSERT
      expect(after.granted['notification'], isTrue);
    });
  });
}

// test/contracts/alarm_permissions_test.dart
void main() {
  group('IAlarmPermissionsService contract', () {
    test('hasAllPermissions returns false when permissions missing', () async {
      // ARRANGE
      final service = MockAlarmPermissionsService();
      when(service.getPermissionSnapshot()).thenAnswer((_) async =>
        PermissionSnapshot(granted: {'notification': false}));

      // ACT
      final result = await service.hasAllPermissions();

      // ASSERT
      expect(result, isFalse);
    });
  });
}
```

### 4. Integration Test Scenarios (`quickstart.md`)

```markdown
# Quickstart: Alarm Permission Setup Validation

## Scenario 1: Time Picker Infinite Scroll (New Alarm Creation)

**Setup**: Fresh app install, no alarms created

**Steps**:
1. Tap "Create Alarm" button
2. Time picker defaults to 8:00 AM
3. Scroll hour wheel backward (7, 6, 5...)
4. Scroll hour wheel forward (8, 9, 10, 11, 12, 1, 2...)
5. Scroll minute wheel in both directions, with infinite scroll

**Expected**:
- Hour wheel scrolls infinitely in both directions
- Minute wheel scrolls infinitely in both directions
- Selected time updates correctly in UI
- AM/PM toggles correctly when crossing 12-hour boundary

**Validates**: FR-001, FR-002, FR-004

---

## Scenario 2: Permission Setup on First Alarms Page Access

**Setup**: Fresh app install, no permissions granted

**Steps**:
1. Navigate to Alarms tab
2. Permission setup screen appears
3. View list of 4+ permission steps (notification, exact alarm, camera, microphone)
4. Each step shows title and description
5. Tap "Grant" on notification permission
6. System permission dialog appears
7. Grant permission
8. App resumes, permission marked as granted with checkmark
9. Tap "Skip" button

**Expected**:
- Permission setup screen shows before alarms list
- Each permission step clearly explains why it's needed
- Granted permissions show checkmark and cannot be re-requested
- Skip button allows bypassing (alarms list appears)

**Validates**: FR-005, FR-006, FR-007, FR-008, FR-009, FR-010, FR-011

---

## Scenario 3: Permission Prompt on Alarm Creation After Skip

**Setup**: User skipped permission setup

**Steps**:
1. On alarms list, tap "Create Alarm"
2. Permission prompt appears
3. Deny notification permission
4. Prompt appears again
5. Grant notification permission
6. Proceed through remaining permissions
7. All permissions granted
8. Alarm creation screen appears

**Expected**:
- Cannot create alarm without permissions
- Denied permissions re-prompt (not infinite loop, but allow retry)
- After all granted, alarm creation proceeds
- User can exit flow to cancel alarm creation

**Validates**: FR-012, FR-013, FR-014

---

## Scenario 4: Permission Revocation Detection

**Setup**: User previously granted all alarm permissions

**Steps**:
1. Go to device Settings > Apps > WillUp > Permissions
2. Revoke "Camera" permission
3. Return to app
4. Navigate to Alarms tab

**Expected**:
- Permission setup screen appears again
- Camera permission shows as not granted
- Other permissions still show as granted
- Must re-grant camera before accessing alarms list

**Validates**: FR-017, FR-018
```

### 5. Agent File Update

Agent file update will be performed by the update script after Phase 1 artifacts are created.

**Output**:
- `data-model.md` with entities above
- `contracts/` directory with interface definitions
- Failing contract tests (implementation doesn't exist yet)
- `quickstart.md` with integration test scenarios
- Updated `CLAUDE.md` via `.specify/scripts/bash/update-agent-context.sh claude`

## Phase 2: Task Planning Approach

*This section describes what the /tasks command will do - DO NOT execute during /plan*

**Task Generation Strategy**:

The `/tasks` command will load `.specify/templates/tasks-template.md` and generate ordered tasks from Phase 1 design documents:

1. **Model Creation Tasks** (from data-model.md):
   - Create PermissionStep model in shared/permissions/models/
   - Create PermissionSnapshot model in shared/permissions/models/
   - Create alarm permission steps configuration

2. **Contract Test Tasks** (from contracts/):
   - Write contract tests for IPermissionManager [P]
   - Write contract tests for IAlarmPermissionsService [P]

3. **Service Implementation Tasks**:
   - Implement PermissionManager service (shared)
   - Implement AlarmPermissionsService (alarm feature)
   - Write unit tests for PermissionManager [P]
   - Write unit tests for AlarmPermissionsService [P]

4. **UI Component Tasks**:
   - Extract and generalize PermissionWizard widget from modes feature
   - Write widget tests for PermissionWizard [P]
   - Modify TimePickerModal to use CupertinoDatePicker
   - Write widget tests for TimePickerModal infinite scroll [P]

5. **Integration Tasks**:
   - Add permission check to AlarmsPage
   - Add permission prompt to CreateEditAlarmScreen
   - Create Riverpod providers for alarm permissions state
   - Wire up permission flow to alarm creation flow

6. **Validation Tasks** (from quickstart.md):
   - Execute Scenario 1: Time picker infinite scroll validation
   - Execute Scenario 2: Permission setup first access validation
   - Execute Scenario 3: Permission prompt after skip validation
   - Execute Scenario 4: Permission revocation detection validation

**Ordering Strategy**:
- TDD order: Contract tests → Service tests → Service implementation → Widget tests → Widget implementation
- Dependency order: Models → Services → UI components → Integration
- Parallel tasks marked [P]: Independent test files, model files

**Estimated Output**: ~25-30 tasks in tasks.md with clear dependencies and parallel execution opportunities

**IMPORTANT**: This phase is executed by the /tasks command, NOT by /plan

## Phase 3+: Future Implementation

*These phases are beyond the scope of the /plan command*

**Phase 3**: Task execution (/tasks command creates tasks.md)
**Phase 4**: Implementation (execute tasks.md following constitutional principles)
**Phase 5**: Validation (run tests, execute quickstart.md scenarios, verify 60fps performance)

## Complexity Tracking

*No constitutional violations - section intentionally left empty*

This implementation follows all constitutional principles:
- Feature-first architecture maintained (alarm feature + shared components)
- Platform-native integration via permission_handler
- Test-first development with contract tests
- MVP simplicity (no AI, no scope creep)
- Future-proofing via shared components for app onboarding reuse

## Progress Tracking

*This checklist is updated during execution flow*

**Phase Status**:
- [x] Phase 0: Research complete (/plan command)
- [x] Phase 1: Design complete (/plan command)
- [x] Phase 2: Task planning approach described (/plan command)
- [ ] Phase 3: Tasks generated (/tasks command)
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS
- [x] Post-Design Constitution Check: PASS
- [x] All NEEDS CLARIFICATION resolved (clarifications documented in spec.md)
- [x] Complexity deviations documented (none)

---
*Based on Constitution v1.2.0 - See `.specify/memory/constitution.md`*
