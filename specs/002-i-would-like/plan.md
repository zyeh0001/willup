
# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]
**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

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

**IMPORTANT**: The /plan command STOPS at step 7. Phases 2-4 are executed by other commands:
- Phase 2: /tasks command creates tasks.md
- Phase 3-4: Implementation execution (manual or via tools)

## Summary
This feature implements a complete alarm management system with list view, creation/editing capabilities, and comprehensive configuration options. Users can:
- View all alarms in a card-based list with preview info (time, name, days, enable/disable toggle)
- Create/edit alarms with time selection, day scheduling, naming, sound selection (OS defaults or local music), snooze configuration (1-5 times, custom duration), vibration toggle, and Extra Load option
- Delete alarms via popup menu
- Schedule alarms that trigger at specified times on selected days following the existing alarm ringing flow

**Technical Approach**: Build on existing alarm infrastructure (`alarm_screen.dart`, `alarm_ringing_screen.dart`) by refactoring screens into feature-first structure, implementing proper data models using Freezed/JSON serialization for persistence, and creating new alarms list page as entry point. Follow existing UI design patterns from modes feature (card-based lists, bottom sheet modals, theme-based styling).

## Technical Context
**Language/Version**: Dart 3.9.2+ / Flutter 3.35.5 (stable)
**Primary Dependencies**: freezed (immutable models), json_serializable (persistence), riverpod (state management), go_router (navigation), flutter_local_notifications (alarm scheduling), shared_preferences (storage)
**Storage**: Local persistence using shared_preferences (JSON), alarm scheduling via native AlarmManager (Android) / UNNotificationCenter (iOS)
**Testing**: flutter test (widget/unit/integration), no test requirements for MVP per constitution
**Target Platform**: Android (primary), iOS (secondary) - Mobile-only app
**Project Type**: mobile (Flutter app with platform-specific native code)
**Performance Goals**: 60fps UI, instant alarm list rendering, <500ms alarm scheduling
**Constraints**: Alarms must fire in background/killed state, max 3 missions per alarm, wake lock during alarm ringing, offline-first (no network required)
**Scale/Scope**: MVP with ~15-20 screens, support unlimited alarms (no artificial limit), local-only data (no cloud sync)

**User-Provided Implementation Details**:
1. Follow current UI design principles from `alarm_screen.dart`, `modes_page.dart`, and `mode_setting_screen.dart` for buttons, cards, and bottom sheet modal behavior
2. Use theme values extensively from `lib/app/theme/dark_theme.dart` (no hardcoded colors/fonts/spacing)
3. Existing alarm flow: `alarm_screen` (setup) → alarm triggers at scheduled time → `alarm_ringing_screen` → user clicks "Start Mission" → `missions_screen` → user clicks "Finish Mission" → alarm dismissed
4. Refactor existing files: Create new `alarms_page` for list view, rename `alarm_screen` to `create_edit_alarm_screen`
5. Current alarm setup works but no data models linked - need to create data models and ensure multi-day alarms create single instance (not multiple)
6. Data model follows DDD structure with Alarm aggregate root, AlarmInstance runtime state, value objects (RecurrenceRule, MissionRequirement, etc.), immutable + versioned models with validation at construction
7. Key entities: Alarm (id, label, timeLocal, timezone, recurrence, enabled, snooze, volumeRamp, vibration, sound, missions, nextTriggerAtLocal, lastTriggerAtLocal, schemaVersion, timestamps), RecurrenceRule (oneTime/weekly), MissionRequirement (Selfie/Voice/Shake), AlarmInstance (runtime tracking)
8. Persistence: Store as JSON in local DB (Hive/Drift), index nextTriggerAtLocal, recompute next trigger after firing/editing
9. Runtime flow: Alarm triggers → create AlarmInstance → "Start Mission" → pausedForMission → timeout if no activity → resume ringing → retry → success → dismiss

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### I. Feature-First Architecture
- [x] Feature organized in `lib/features/alarm/` structure (already exists)
- [x] Feature is self-contained with models, services, screens (presentation/), providers
- [x] Cross-feature dependencies are minimal: only depends on shared widgets, core services, and theme
- [x] Feature is independently testable (no test requirements for MVP per constitution)

### II. Mission-Based Control Flow (if alarm/mission related)
- [x] Alarm pause/resume behavior already implemented in existing `alarm_ringing_screen.dart` and `missions_screen.dart`
- [x] Mission completion enforced before alarm dismissal (existing flow)
- [x] Inactivity detection (30-second timeout) - need to verify existing implementation
- [x] Mission validation mechanism defined (3 mission types: shake, selfie, voice)
- [x] Mission progress persistence planned via AlarmInstance model

### III. Test-First Development
- [x] Test strategy: No test requirements for MVP per constitution Principle III
- [x] Tests will be written before implementation: N/A (no test requirements for MVP)
- [x] Target ≥70% code coverage: N/A (no test requirements for MVP)

### IV. Platform-Native Integration (if using native features)
- [x] Native platform channels identified: flutter_local_notifications for alarm scheduling, native AlarmManager (Android) / UNNotificationCenter (iOS)
- [x] Permission handling strategy: Existing permission handling in AlarmSchedulerService, notification permissions required
- [x] Platform-specific code isolation: android/ and ios/ directories for native alarm implementation

### V. MVP Simplicity & Future-Proofing
- [x] AI services stubbed: Mission validation uses stubbed AI for selfie mission (per constitution)
- [x] No scope creep beyond MVP requirements: Implementing only features from spec (alarms list, create/edit, sound selection, snooze, vibration, scheduling)
- [x] Architecture supports future API integration: Data models designed with versioning (schemaVersion field), service interfaces ready for future enhancement
- [x] Complexity justified: DDD-style data modeling necessary for complex alarm scheduling with recurring patterns and runtime state tracking

### VI. Modes System Architecture (not applicable)
- N/A - This feature is alarm-related, not modes-related

## Project Structure

### Documentation (this feature)
```
specs/[###-feature]/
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
│   ├── alarm/
│   │   ├── models/                      # NEW: Alarm, AlarmInstance, RecurrenceRule, etc.
│   │   │   ├── alarm.dart
│   │   │   ├── alarm.freezed.dart       # Generated by freezed
│   │   │   ├── alarm.g.dart             # Generated by json_serializable
│   │   │   ├── alarm_instance.dart
│   │   │   ├── recurrence_rule.dart
│   │   │   ├── mission_requirement.dart
│   │   │   ├── snooze_config.dart
│   │   │   ├── volume_ramp.dart
│   │   │   ├── vibration_config.dart
│   │   │   └── alarm_sound.dart
│   │   ├── presentation/
│   │   │   ├── alarms_page.dart         # NEW: List view with alarm cards
│   │   │   ├── create_edit_alarm_screen.dart  # RENAME from alarm_screen.dart
│   │   │   ├── alarm_ringing_screen.dart      # EXISTS
│   │   │   ├── widgets/
│   │   │   │   ├── alarm_card.dart      # NEW: Reusable alarm card widget
│   │   │   │   ├── day_selector.dart    # Refactor from existing day_section.dart
│   │   │   │   ├── time_picker_modal.dart
│   │   │   │   ├── sound_picker_modal.dart  # NEW: Bottom sheet for sound selection
│   │   │   │   ├── snooze_config_modal.dart # NEW: Bottom sheet for snooze config
│   │   │   │   └── [existing widgets]
│   │   ├── providers/                   # NEW: Riverpod providers
│   │   │   ├── alarms_provider.dart     # Global alarm list state
│   │   │   ├── alarm_repository_provider.dart
│   │   │   └── alarm_instance_provider.dart
│   │   ├── services/
│   │   │   ├── alarm_repository.dart    # NEW: CRUD operations for alarms
│   │   │   ├── alarm_scheduler_service.dart  # EXISTS, needs update
│   │   │   └── next_trigger_calculator.dart  # NEW: Calculate next alarm trigger
│   ├── missions/                        # EXISTS
│   └── modes/                           # EXISTS
├── core/
│   ├── services/
│   │   ├── alarm_scheduler_service.dart # EXISTS
│   │   ├── alarm_sound_service.dart     # EXISTS
│   │   └── native_alarm_service.dart    # EXISTS
│   └── utils/
│       └── timezone_helper.dart         # NEW: IANA timezone utilities
├── shared/
│   └── widgets/
│       ├── settings_card.dart           # EXISTS (from modes)
│       └── name_field.dart              # EXISTS (from modes)
└── app/
    ├── theme/
    │   └── dark_theme.dart              # EXISTS
    └── router.dart                      # EXISTS, needs route updates

android/
└── app/src/main/kotlin/              # Native AlarmManager integration (EXISTS)

ios/
└── Runner/                            # UNNotificationCenter integration (EXISTS)

test/
└── (no tests required for MVP)
```

**Structure Decision**: Mobile Flutter app (Option 3 pattern) using feature-first architecture. The alarm feature is organized under `lib/features/alarm/` with complete separation of concerns: models (data), presentation (UI), providers (state), and services (business logic). Platform-specific native code in android/ and ios/ directories handles alarm scheduling. Follows existing patterns from modes feature.

## Phase 0: Outline & Research
1. **Extract unknowns from Technical Context** above:
   - For each NEEDS CLARIFICATION → research task
   - For each dependency → best practices task
   - For each integration → patterns task

2. **Generate and dispatch research agents**:
   ```
   For each unknown in Technical Context:
     Task: "Research {unknown} for {feature context}"
   For each technology choice:
     Task: "Find best practices for {tech} in {domain}"
   ```

3. **Consolidate findings** in `research.md` using format:
   - Decision: [what was chosen]
   - Rationale: [why chosen]
   - Alternatives considered: [what else evaluated]

**Output**: research.md with all NEEDS CLARIFICATION resolved

## Post-Design Constitution Re-Check
*Gate passed: All principles maintained after design phase*

### I. Feature-First Architecture ✅
- [x] Models organized in `lib/features/alarm/models/` with proper freezed structure
- [x] Providers scoped to `lib/features/alarm/providers/` (alarmsProvider, alarmRepositoryProvider)
- [x] Services in `lib/features/alarm/services/` (AlarmRepository, NextTriggerCalculator)
- [x] UI in `lib/features/alarm/presentation/` (screens + widgets)
- [x] Cross-feature dependencies minimal: only shared widgets (SettingsCard, NameField from modes), theme, and core services

### II. Mission-Based Control Flow ✅
- [x] AlarmInstance model tracks runtime state (ringing → pausedForMission → dismissed)
- [x] MissionProgress union type tracks real-time mission execution
- [x] Inactivity timeout (30s) embedded in MissionRequirement models
- [x] Integration with existing alarm ringing flow maintained

### III. Test-First Development ✅
- [x] No test requirements for MVP (per constitution)
- [x] Test contracts documented in ui-contracts.md for future implementation

### IV. Platform-Native Integration ✅
- [x] Leverages existing AlarmSchedulerService (flutter_local_notifications)
- [x] Uses platform-native AlarmManager (Android) / UNNotificationCenter (iOS)
- [x] Permission handling already in place (notification permissions)

### V. MVP Simplicity & Future-Proofing ✅
- [x] No AI services added (mission validation already stubbed in existing code)
- [x] Data models versioned (schemaVersion field) for future migrations
- [x] AlarmSound union type ready for future sound sources
- [x] No scope creep: only spec requirements implemented

**Conclusion**: All constitutional principles upheld. Design phase complete, ready for Phase 2.

---

## Phase 1: Design & Contracts
*Prerequisites: research.md complete*

**Status**: ✅ COMPLETE

**Completed Artifacts**:

1. ✅ **Entities extracted** → `data-model.md`:
   - 10 core entities: Alarm (aggregate root), AlarmInstance, TimeLocal, RecurrenceRule, SnoozeConfig, VolumeRamp, VibrationConfig, AlarmSound, MissionRequirement, MissionProgress
   - All validation rules documented (max 3 missions, time ranges, volume constraints)
   - State machine defined: scheduled → ringing → pausedForMission → {timeout/success} → dismissed

2. ✅ **UI contracts generated** → `/contracts/ui-contracts.md`:
   - 5 screen contracts (AlarmsPage, CreateEditAlarmScreen, SoundPickerModal, SnoozeConfigModal, AlarmCard)
   - 2 provider contracts (alarmsProvider, alarmRepositoryProvider)
   - Navigation contract (route table with go_router)
   - 4 interaction flows (time, day, sound, save)
   - Error handling contracts

3. ✅ **Test scenarios extracted** → `quickstart.md`:
   - 5 user flows documented (create, edit, toggle, delete, alarm trigger)
   - Integration test steps defined
   - Success criteria checklist (14 items)
   - Performance benchmarks specified

4. ✅ **Agent context updated** → `CLAUDE.md`:
   - Ran `.specify/scripts/bash/update-agent-context.sh claude`
   - Added Dart 3.9.2+ / Flutter 3.35.5 stack info
   - Added freezed, riverpod, Hive dependencies
   - Added local persistence + alarm scheduling context

**Output**: data-model.md ✅, /contracts/ui-contracts.md ✅, quickstart.md ✅, CLAUDE.md ✅

## Phase 2: Task Planning Approach
*This section describes what the /tasks command will do - DO NOT execute during /plan*

**Task Generation Strategy**:
1. **Load base template**: `.specify/templates/tasks-template.md` as foundation
2. **Generate from design artifacts**:
   - From `data-model.md`: Create model files + code generation tasks
   - From `ui-contracts.md`: Create screen/widget implementation tasks
   - From `quickstart.md`: Create integration validation tasks
3. **Task categories**:
   - **Setup tasks**: Install dependencies, update pubspec.yaml, run build_runner
   - **Model tasks** [P]: Create each freezed model (Alarm, AlarmInstance, RecurrenceRule, etc.)
   - **Service tasks**: AlarmRepository, NextTriggerCalculator, update AlarmSchedulerService
   - **Provider tasks**: alarmsProvider, alarmRepositoryProvider
   - **UI tasks**: AlarmsPage, CreateEditAlarmScreen, modals, widgets (AlarmCard, etc.)
   - **Integration tasks**: Update router, initialize repository in main.dart
   - **Refactor tasks**: Rename alarm_screen.dart → create_edit_alarm_screen.dart
   - **Validation tasks**: Run quickstart flows, verify persistence

**Ordering Strategy**:
- **Phase A (Foundation)**: Setup → Models → Services → Providers [dependencies flow]
- **Phase B (UI)**: Screens → Widgets → Modals [can parallelize within phase]
- **Phase C (Integration)**: Router → Main → Refactor [sequential]
- **Phase D (Validation)**: Quickstart flows → Performance checks [final]

**Dependency Rules**:
- Models must complete before services (services depend on models)
- Services must complete before providers (providers use services)
- Providers must complete before UI (UI consumes providers)
- Parallel execution [P] only within same layer (e.g., all models can be parallel)

**Estimated Output**:
- 35-40 numbered, dependency-ordered tasks in tasks.md
- 8-10 tasks marked [P] for parallel execution
- 5 major task groups (Setup, Models, Services/Providers, UI, Integration)

**Task Granularity**:
- Each model file = 1 task (e.g., "Create Alarm model with freezed")
- Each screen = 1 task (e.g., "Implement AlarmsPage with alarm list")
- Each modal = 1 task (e.g., "Create SoundPickerModal bottom sheet")
- Each service = 1 task (e.g., "Implement NextTriggerCalculator")
- Integration = 1-2 tasks (router update + main.dart initialization)

**IMPORTANT**: This phase is executed by the `/tasks` command, NOT by `/plan`

**Next Command**: Run `/tasks` to generate `tasks.md` from this plan

## Phase 3+: Future Implementation
*These phases are beyond the scope of the /plan command*

**Phase 3**: Task execution (/tasks command creates tasks.md)  
**Phase 4**: Implementation (execute tasks.md following constitutional principles)  
**Phase 5**: Validation (run tests, execute quickstart.md, performance validation)

## Complexity Tracking
*Fill ONLY if Constitution Check has violations that must be justified*

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |


## Progress Tracking
*This checklist is updated during execution flow*

**Phase Status**:
- [x] Phase 0: Research complete (/plan command) ✅
- [x] Phase 1: Design complete (/plan command) ✅
- [x] Phase 2: Task planning complete (/plan command - describe approach only) ✅
- [x] Phase 3: Tasks generated (/tasks command) ✅
- [ ] Phase 4: Implementation complete - **NEXT STEP**
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS ✅
- [x] Post-Design Constitution Check: PASS ✅
- [x] All NEEDS CLARIFICATION resolved ✅
- [x] Complexity deviations documented (none - all justified) ✅

**Execution Timeline**:
- 2025-10-12: Phase 0 complete (research.md)
- 2025-10-12: Phase 1 complete (data-model.md, ui-contracts.md, quickstart.md, CLAUDE.md)
- 2025-10-12: Phase 2 complete (task planning approach documented)
- 2025-10-12: Phase 3 complete (tasks.md with 52 tasks generated)
- Next: Execute tasks.md (Phase 4: Implementation)

---
*Based on Constitution v1.1.1 - See `.specify/memory/constitution.md`*
