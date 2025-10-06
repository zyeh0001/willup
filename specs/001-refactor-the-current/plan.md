
# Implementation Plan: Alarm Flow Refactoring

**Branch**: `001-refactor-the-current` | **Date**: 2025-10-06 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/Users/charles.yeh/Documents/Charles/Apps/willup/specs/001-refactor-the-current/spec.md`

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
Refactor the existing alarm flow code into modular components following feature-first architecture. Extract reusable widgets (TimePicker, DaySelector, OptionCard) to `lib/shared/widgets/` for use across alarm, pre-sleep, and study mode features. Decompose AlarmScreen into smaller, focused widget modules while preserving all existing functionality.

## Technical Context
**Language/Version**: Dart 3.9.2, Flutter 3.35.5 (stable channel)
**Primary Dependencies**: go_router (navigation), flutter_local_notifications (alarm scheduling), existing alarm services
**Storage**: N/A (refactoring only, no data model changes)
**Testing**: Flutter test framework (widget tests, unit tests)
**Target Platform**: Mobile (iOS 15+, Android)
**Project Type**: mobile (Flutter app structure)
**Performance Goals**: 60fps UI, maintain current alarm reliability
**Constraints**: Must preserve all existing alarm functionality, no breaking changes to alarm scheduling logic
**Scale/Scope**: Refactor ~500 lines alarm screen, extract 3 shared widgets, create 6 feature-specific modules

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### I. Feature-First Architecture
- [x] Feature organized in `lib/features/alarm/` structure (already exists, will enhance modularity)
- [x] Alarm modules will be self-contained within feature directory
- [x] Cross-feature dependencies minimal: only shared widgets in `lib/shared/widgets/`
- [x] Refactored widgets will be independently testable

### II. Mission-Based Control Flow (if alarm/mission related)
- [x] N/A - Refactoring preserves existing alarm logic, no changes to control flow
- [x] Existing alarm scheduling and mission flow preserved as-is
- [x] No modifications to alarm pause/resume or mission validation

### III. Test-First Development
- [x] Test strategy defined: Widget tests for extracted components, unit tests for modules
- [x] Tests will be written before refactoring (TDD: ensure tests pass before and after)
- [x] Code coverage maintained at current levels (refactoring doesn't reduce coverage)

### IV. Platform-Native Integration (if using native features)
- [x] N/A - Refactoring only, no changes to native platform integration
- [x] Existing alarm scheduling service remains unchanged
- [x] Platform-specific code already isolated

### V. MVP Simplicity & Future-Proofing
- [x] N/A - No AI services involved in this refactoring
- [x] Scope strictly limited to code organization (no new features)
- [x] Architecture improvement enables future feature reuse (pre-sleep, study mode)
- [x] No complexity violations - refactoring reduces complexity

## Project Structure

### Documentation (this feature)
```
specs/001-refactor-the-current/
├── plan.md              # This file (/plan command output)
├── research.md          # Phase 0 output (/plan command)
├── data-model.md        # Phase 1 output (/plan command) - N/A for refactoring
├── quickstart.md        # Phase 1 output (/plan command)
├── contracts/           # Phase 1 output (/plan command) - Widget APIs
└── tasks.md             # Phase 2 output (/tasks command - NOT created by /plan)
```

### Source Code (repository root)
```
lib/
├── features/
│   └── alarm/
│       ├── presentation/
│       │   ├── alarm_screen.dart          # Main orchestrator (refactored)
│       │   └── widgets/                    # NEW: Alarm-specific widgets
│       │       ├── time_section.dart
│       │       ├── day_section.dart
│       │       ├── name_section.dart
│       │       ├── mission_section.dart
│       │       ├── options_section.dart
│       │       └── save_section.dart
│       └── alarm_ringing_screen.dart      # Unchanged
├── shared/
│   └── widgets/                            # NEW: Shared widget directory
│       ├── time_picker.dart                # Extracted from alarm
│       ├── day_selector.dart               # Extracted from alarm
│       └── option_card.dart                # Extracted from alarm
└── core/
    └── services/
        ├── alarm_scheduler_service.dart    # Unchanged
        ├── alarm_sound_service.dart        # Unchanged
        └── native_alarm_service.dart       # Unchanged

test/
├── widget_test.dart
└── shared/
    └── widgets/                            # NEW: Tests for shared widgets
        ├── time_picker_test.dart
        ├── day_selector_test.dart
        └── option_card_test.dart
```

**Structure Decision**: Mobile Flutter app following feature-first architecture. Refactoring creates new `lib/shared/widgets/` directory for reusable components and new `lib/features/alarm/presentation/widgets/` for alarm-specific sections. Core alarm services remain unchanged in `lib/core/services/`.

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
- Generate tasks from Phase 1 widget contracts and quickstart validation steps
- Each shared widget → widget test task [P] + implementation task [P]
- Each alarm section widget → implementation task [P]
- AlarmScreen refactor → integration task (depends on all widgets)
- Quickstart validation → final verification task

**Ordering Strategy** (Refactoring-Specific):
1. **Setup**: Create directory structure for shared widgets and alarm sections
2. **Tests First (TDD)**: Write widget tests for TimePicker, DaySelector, OptionCard [P]
3. **Extract Shared**: Implement TimePicker, DaySelector, OptionCard (tests must pass) [P]
4. **Create Sections**: Implement alarm section widgets using shared widgets [P]
5. **Refactor Main**: Update AlarmScreen to use section widgets (depends on all above)
6. **Validate**: Run quickstart verification, ensure all functionality preserved
7. **Cleanup**: Remove old widget code from AlarmScreen

**Estimated Output**: ~15-18 tasks (fewer than typical feature due to no new functionality)

**IMPORTANT**: This phase is executed by the /tasks command, NOT by /plan

## Phase 3+: Future Implementation
*These phases are beyond the scope of the /plan command*

**Phase 3**: Task execution (/tasks command creates tasks.md)  
**Phase 4**: Implementation (execute tasks.md following constitutional principles)  
**Phase 5**: Validation (run tests, execute quickstart.md, performance validation)

## Complexity Tracking
*Fill ONLY if Constitution Check has violations that must be justified*

No constitutional violations. This refactoring **reduces** complexity by:
- Extracting reusable widgets (reduces duplication)
- Modularizing AlarmScreen (improves maintainability)
- Following feature-first architecture (improves organization)
- Enforcing strict theme adherence (improves consistency)


## Progress Tracking
*This checklist is updated during execution flow*

**Phase Status**:
- [x] Phase 0: Research complete (/plan command) - research.md created
- [x] Phase 1: Design complete (/plan command) - contracts/, data-model.md, quickstart.md, CLAUDE.md updated
- [x] Phase 2: Task planning complete (/plan command - describe approach only) - Strategy documented above
- [ ] Phase 3: Tasks generated (/tasks command)
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS - All requirements met, refactoring scope clear
- [x] Post-Design Constitution Check: PASS - No violations, reduces complexity
- [x] All NEEDS CLARIFICATION resolved - No unknowns, refactoring well-defined
- [x] Complexity deviations documented - None, refactoring improves architecture

---
*Based on Constitution v1.1.1 - See `.specify/memory/constitution.md`*
