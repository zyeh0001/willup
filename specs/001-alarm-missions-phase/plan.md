
# Implementation Plan: Alarm Missions (Phase 1)

**Branch**: `001-alarm-missions-phase` | **Date**: 2025-10-22 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/Users/charles.yeh/Documents/Charles/Apps/willup/specs/001-alarm-missions-phase/spec.md`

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
Enable users to add and complete "missions" as part of the alarm experience, ensuring alarms can only be dismissed after completing a task. Phase 1 focuses on building the mission selection UI with a single mission type (mirror photo), integrating with the existing alarm system, and implementing the mission execution flow with a 30-second idle timer. The implementation prioritizes UI development first (mission selection page linked to existing Missions button) to enable easier testing, uses shared widgets from `lib/shared/`, and strictly follows the dark theme defined in `lib/app/theme/dark_theme.dart`.

**Key Technical Decisions**:
- Start with Mission Selection page UI (accessible via existing Missions button)
- Use grid layout matching reference screenshots for mission cards
- Leverage existing shared widgets (option_card.dart, settings_card.dart, etc.)
- Implement extensible mission architecture supporting future mission types
- Stub photo validation (any photo = success) per MVP principle
- Background idle timer with force-close resilience

## Technical Context
**Language/Version**: Flutter 3.35.5 (stable), Dart ^3.9.2
**Primary Dependencies**:
- `riverpod`/`hooks_riverpod` - State management
- `go_router` - Navigation
- `flutter_local_notifications` - Alarm scheduling
- `camera`/`image_picker` - Photo mission camera access
- `permission_handler` - Camera permission management
- `freezed` - Immutable data models
- `wakelock_plus` - Screen wake lock during alarm

**Storage**: `shared_preferences` for alarm/mission configuration persistence
**Testing**: N/A - No tests for MVP per user requirement
**Target Platform**: Android & iOS mobile (primary: Android)
**Project Type**: Mobile (Flutter feature-first architecture)
**Performance Goals**: 60 fps UI, <100ms alarm trigger latency, <50ms mission interaction response
**Constraints**:
- Must use dark theme only (lib/app/theme/dark_theme.dart)
- Must use shared widgets from lib/shared/
- No hardcoded colors/fonts/spacing
- Mission execution must survive app force-close (30s idle timer persistence)
- Camera permission required for photo mission

**Scale/Scope**:
- Phase 1: 1 mission type (mirror photo), 5-6 new screens/widgets
- Future phases: 2 additional mission types (voice, shake)
- Estimated ~8-12 new Dart files for this phase

**Implementation Priority** (from user requirements):
1. Build Mission Selection page UI first (grid layout matching reference screenshots)
2. Link to existing Missions button for easier testing
3. Use shared widgets: `option_card.dart`, `settings_card.dart`, `fixed_save_button.dart`
4. Follow theme colors strictly (AppColors.primaryA10-60, surfaceA10-60)
5. Reference UI screenshots: Mission grid with icon, title, description per card

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### I. Feature-First Architecture
- [x] Feature organized in `lib/features/missions/` structure
- [x] Feature is self-contained with models, services, screens, providers
- [x] Cross-feature dependencies minimal: only alarm model extension (FR-011), shared widgets, theme
- [x] Feature independently testable (mission logic isolated from alarm logic)

**Rationale**: Follows feature-first architecture. Missions feature lives in `lib/features/missions/` with:
- `models/`: Mission, MissionConfiguration, MissionProgress entities
- `services/`: Mission validation, idle timer, camera integration
- `screens/`: Mission selection page, mission details bottom sheet, mission execution page, success page
- `providers/`: Mission state management via Riverpod
- Dependencies on alarm feature only through alarm model extension (adding optional mission field)

### II. Mission-Based Control Flow (alarm/mission related)
- [x] Alarm pause/resume behavior implemented: alarm pauses on "Start Mission" (FR-024), resumes after 30s idle timeout (FR-030)
- [x] Mission completion enforced before alarm dismissal (FR-032)
- [x] Inactivity detection (30-second timeout) planned: FR-027, FR-028, FR-029, FR-030
- [x] Mission validation mechanism defined: Phase 1 accepts any photo (FR-039), extensible for future validation (FR-040)
- [x] Mission progress persistence planned: FR-022 (survives force-close), MissionProgress entity tracks countdown state

**Rationale**: Core mission-based control flow fully specified. 30-second idle timer with mission-specific interaction detection (FR-028) ensures users cannot indefinitely pause alarm. Force-close resilience (FR-022, FR-023) maintains timer integrity.

### III. Test-First Development
- [x] Tests completely deferred for MVP per user requirement
- [x] No test scaffolding or contract tests in Phase 1
- [x] Focus on implementation only

**Rationale**: User explicitly requested "remove all tests in the plan". MVP delivery prioritized over test coverage. Future test implementation when feature stabilizes.

### IV. Platform-Native Integration
- [x] Native platform channels identified: `camera`/`image_picker` for photo capture (FR-037), `permission_handler` for camera permissions (FR-035)
- [x] Permission handling strategy documented: Request on "Try"/"Confirm" tap (FR-035), fallback to mission selection on denial (FR-036)
- [x] Platform-specific code isolation: Flutter plugins handle native bridging, no custom android/ios code required for Phase 1

**Rationale**: Camera access via `camera` plugin abstracts platform specifics. Permission flow clearly defined in FR-035/FR-036. No custom native code needed for Phase 1 scope.

### V. MVP Simplicity & Future-Proofing
- [x] AI services stubbed: Photo validation accepts any photo in Phase 1 (FR-039), AI mirror detection deferred to future PR (FR-040)
- [x] No scope creep: Only mirror photo mission in Phase 1 (FR-003), extensible architecture for future missions (FR-004)
- [x] Architecture supports future integration: Mission interface designed for pluggable validation (FR-004), validation logic replaceable without breaking changes
- [x] Complexity justified: See Complexity Tracking (none required - aligned with MVP principles)

**Rationale**: Follows MVP Simplicity principle. Photo validation stubbed per Constitution Principle V. Extensible mission architecture (FR-004) enables future voice/shake missions without refactoring.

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
│   ├── missions/                    # NEW: Mission feature (this PR)
│   │   ├── models/
│   │   │   ├── mission.dart        # Mission type definition
│   │   │   ├── mission_config.dart # User-selected mission configuration
│   │   │   └── mission_progress.dart # Runtime execution state
│   │   ├── services/
│   │   │   ├── mission_validator.dart # Photo validation (stubbed)
│   │   │   ├── idle_timer_service.dart # 30-second timeout tracker
│   │   │   └── camera_service.dart     # Camera access wrapper
│   │   ├── screens/
│   │   │   ├── mission_selection_page.dart  # Mission grid (FR-002)
│   │   │   ├── mission_execution_page.dart  # Camera + timer (FR-026)
│   │   │   └── mission_success_page.dart    # Completion screen (FR-033)
│   │   ├── widgets/
│   │   │   ├── mission_card.dart           # Grid card widget
│   │   │   └── mission_details_sheet.dart  # Bottom sheet modal (FR-006)
│   │   └── providers/
│   │       ├── mission_state_provider.dart # Mission selection state
│   │       └── mission_execution_provider.dart # Idle timer + progress
│   └── alarm/                       # EXISTING: Alarm feature (extend)
│       └── models/
│           └── alarm.dart          # MODIFY: Add missionConfig field (FR-011)
├── shared/                          # EXISTING: Shared utilities
│   └── widgets/                     # USE: option_card, settings_card, etc.
└── app/
    └── theme/
        └── dark_theme.dart         # EXISTING: Theme source of truth

```

**Structure Decision**: Mobile Flutter feature-first architecture. New `lib/features/missions/` module with complete isolation except alarm model extension. Reuses existing shared widgets (`lib/shared/widgets/`) and dark theme (`lib/app/theme/dark_theme.dart`). No tests for MVP (deferred). No backend/API component needed (local-only feature).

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

## Phase 1: Design & Contracts
*Prerequisites: research.md complete*

1. **Extract entities from feature spec** → `data-model.md`:
   - Entity name, fields, relationships
   - Validation rules from requirements
   - State transitions if applicable

2. **Generate API contracts** from functional requirements:
   - For each user action → endpoint
   - Use standard REST/GraphQL patterns
   - Output OpenAPI/GraphQL schema to `/contracts/`

3. **Generate contract tests** from contracts:
   - One test file per endpoint
   - Assert request/response schemas
   - Tests must fail (no implementation yet)

4. **Extract test scenarios** from user stories:
   - Each story → integration test scenario
   - Quickstart test = story validation steps

5. **Update agent file incrementally** (O(1) operation):
   - Run `.specify/scripts/bash/update-agent-context.sh claude`
     **IMPORTANT**: Execute it exactly as specified above. Do not add or remove any arguments.
   - If exists: Add only NEW tech from current plan
   - Preserve manual additions between markers
   - Update recent changes (keep last 3)
   - Keep under 150 lines for token efficiency
   - Output to repository root

**Output**: data-model.md, /contracts/*, failing tests, quickstart.md, agent-specific file

## Phase 2: Task Planning Approach
*This section describes what the /tasks command will do - DO NOT execute during /plan*

**Task Generation Strategy**:
- Load `.specify/templates/tasks-template.md` as base
- Generate tasks from Phase 1 design docs (data-model.md, contracts/, quickstart.md)
- **No tests** per user requirement ("remove all tests in the plan")
- Focus on implementation only

**Task Categories**:
1. **Data Models** (from data-model.md):
   - Create `Mission` abstract class [P]
   - Create `PhotoMission` implementation [P]
   - Create `MissionConfiguration` freezed model [P]
   - Create `MissionProgress` freezed model [P]
   - Create enums (MissionState, MissionInteraction) [P]
   - Extend `Alarm` model with missionConfig field

2. **Services** (from research.md):
   - Create `MissionValidator` service (stubbed validation) [P]
   - Create `IdleTimerService` (30s countdown + persistence) [P]
   - Create `CameraService` wrapper (permission + capture) [P]

3. **State Providers** (from state_provider_contract.md):
   - Create `missionDefinitionsProvider` (static list) [P]
   - Create `missionStateProvider` (selection state) [P]
   - Create `missionExecutionProvider` (idle timer + execution)
   - Update `alarmProvider` (add mission methods)

4. **UI Widgets** (from navigation_contract.md + user requirements):
   - **Priority 1**: Mission Selection Page (grid layout) - link to existing Missions button
   - **Priority 2**: Mission Card widget (reuse shared widget patterns)
   - **Priority 3**: Mission Details Bottom Sheet
   - **Priority 4**: Mission Execution Page (camera UI + progress bar)
   - **Priority 5**: Mission Success Page

5. **Navigation** (from navigation_contract.md):
   - Add go_router routes for missions
   - Link existing Missions button to `/missions` route
   - Configure back button behavior

**Ordering Strategy**:
1. Models first (no dependencies) - all [P] parallelizable
2. Services next (depend on models)
3. Providers (depend on services)
4. UI widgets last (depend on providers)
5. **User priority**: Mission Selection Page FIRST for easier testing

**Estimated Output**: 20-25 numbered implementation tasks in tasks.md (no test tasks)

**IMPORTANT**: This phase is executed by the /tasks command, NOT by /plan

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
- [x] Phase 0: Research complete (/plan command) - research.md created
- [x] Phase 1: Design complete (/plan command) - data-model.md, contracts/, quickstart.md, CLAUDE.md updated
- [x] Phase 2: Task planning complete (/plan command - approach described)
- [x] Phase 3: Tasks generated (/tasks command) - tasks.md created with 28 implementation tasks
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed (run quickstart.md scenarios)

**Gate Status**:
- [x] Initial Constitution Check: PASS (all principles satisfied)
- [x] Post-Design Constitution Check: PASS (feature-first architecture confirmed)
- [x] All NEEDS CLARIFICATION resolved (Technical Context complete)
- [x] Complexity deviations documented (none - aligned with constitution)

**Artifacts Generated**:
- [x] `/specs/001-alarm-missions-phase/plan.md` (this file)
- [x] `/specs/001-alarm-missions-phase/research.md` (7 technical decisions)
- [x] `/specs/001-alarm-missions-phase/data-model.md` (10 entities + relationships)
- [x] `/specs/001-alarm-missions-phase/contracts/navigation_contract.md` (5 routes + flows)
- [x] `/specs/001-alarm-missions-phase/contracts/state_provider_contract.md` (4 providers)
- [x] `/specs/001-alarm-missions-phase/quickstart.md` (10 acceptance scenarios)
- [x] `/specs/001-alarm-missions-phase/tasks.md` (28 implementation tasks, 12 parallelizable)
- [x] `/CLAUDE.md` (updated with mission context)

---
*Based on Constitution v1.1.1 - See `.specify/memory/constitution.md`*
