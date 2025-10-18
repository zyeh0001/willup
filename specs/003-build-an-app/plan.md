# Implementation Plan: App Blocker for Modes

**Branch**: `003-build-an-app` | **Date**: 2025-10-17 | **Spec**: [specs/003-build-an-app/spec.md](specs/003-build-an-app/spec.md)
**Input**: Feature specification from `/specs/003-build-an-app/spec.md`

## Summary
App Blocker enhances Modes by letting users enable a per-mode list of distracting apps and websites that trigger a soft-block redirect to the Mode Session screen. Delivery requires a new toggle and picker inside the Mode editor, a guided permission sequence, persistent per-mode selections, and Android-native interception (AccessibilityService, Usage Access, Notification Listener) that works for split-screen and pop-up windows while keeping UI responsive.

## Technical Context
**Language/Version**: Flutter (Dart SDK ^3.9.2)
**Primary Dependencies**: flutter_riverpod, go_router, hive, android accessibility + usage stats (via MethodChannel)
**Storage**: Hive boxes for modes and block logs
**Testing**: flutter_test, integration_test, golden tests for picker UI
**Target Platform**: Android 13+ primary (iOS follow-up outside current scope)
**Project Type**: mobile
**Performance Goals**: Maintain 60 fps UI; detect and redirect blocked launches within 300 ms; keep background service CPU <3% average.
**Constraints**: Reuse existing Mode edit/session scaffolding; respect strict mode persistence; minimize battery impact; permissions must follow Usage -> Notification -> Accessibility order.
**Scale/Scope**: Single mobile app with three Mode types; expect up to 200 blocked targets per Mode and dozens of block events per session.

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### I. Feature-First Architecture
- [x] Feature work scoped to `lib/features/modes/*` with supporting services under `lib/core/` as needed.
- [x] Models, services, screens, and providers will stay within the Modes feature boundaries.
- [x] Cross-feature dependencies limited to shared UI/providers in `lib/shared` and `lib/core` with documentation in code comments.
- [x] Feature remains testable via widget, unit, and integration tests focused on Modes.

### II. Mission-Based Control Flow (if alarm/mission related)
- [x] Not applicable; no alarm missions are modified, and Mode redirects continue to respect existing mission flows.
- [x] Not applicable; alarm dismissal logic unchanged.
- [x] Not applicable; inactivity timer for alarms not impacted.
- [x] Not applicable; mission validation untouched.
- [x] Not applicable; mission persistence unaffected.

### III. Test-First Development
- [x] Define widget tests for toggle/picker, unit tests for data/state, integration tests for blocking flow.
- [x] Commit to TDD ordering (tests before implementation) per constitution.
- [x] Ensure combined business logic coverage for Modes stays >=70%.

### IV. Platform-Native Integration (if using native features)
- [x] MethodChannel `com.willup.app_blocker/service` connects Flutter with Android AccessibilityService.
- [x] Permission onboarding documented and validated against Android settings contracts.
- [x] Native code isolated under `android/app/src/main/java/com/willup/appblocker` (new package) with Flutter wrapper in `lib/core/services`.

### V. MVP Simplicity & Future-Proofing
- [x] No AI integrations added; scope limited to app blocking MVP.
- [x] Aligns with constitution principle VI (Modes architecture) and avoids feature creep.
- [x] Design keeps platform channel extensible for future iOS Screen Time work.
- [x] Complexity justified by MVP requirement for split-screen and webview coverage.

## Project Structure
```
lib/
- app/
  - router.dart
  - theme/
- core/
  - services/
- features/
  - alarm/
  - missions/
  - modes/
    - data/
    - domain/
    - presentation/
  - settings/
- shared/
  - widgets/

android/
- app/src/main/java/com/willup/appblocker/ (new native service + helpers)

test/
- features/modes/ (widget, unit, integration tests)
```

**Structure Decision**: Single Flutter mobile application; all new Dart code lives inside `lib/features/modes`, shared services in `lib/core/services`, and Android native integrations under `android/app/src/main/java` packaged by feature.

## Phase 0: Outline & Research
1. Resolved unknowns documented in `research.md`:
   - Chosen combination of AccessibilityService and UsageEvents for interception speed and accuracy.
   - URL extraction heuristics covering browsers, custom tabs, and webviews.
   - Permission onboarding order and guard rails.
   - Policy for preventing overlapping Modes and background performance guardrails.
2. No remaining NEEDS CLARIFICATION markers; research outcomes feed directly into design decisions.

*Output*: [`research.md`](specs/003-build-an-app/research.md)

## Phase 1: Design & Contracts
1. Data model extensions captured in [`data-model.md`](specs/003-build-an-app/data-model.md) for `AppBlockerSettings`, `BlockedTarget`, `PermissionSnapshot`, and `BlockAttemptLog`.
2. Platform and UX contracts defined:
   - [`contracts/app_blocker_platform_contract.md`](specs/003-build-an-app/contracts/app_blocker_platform_contract.md)
   - [`contracts/permission_onboarding_flow.md`](specs/003-build-an-app/contracts/permission_onboarding_flow.md)
3. Contract tests will be scaffolded as failing tests in `test/features/modes/app_blocker/` before implementation (tracked for /tasks).
4. Quickstart validation steps drafted in [`quickstart.md`](specs/003-build-an-app/quickstart.md) covering permissions, blocking flows, and multi-window scenarios.
5. Agent guidance updated via `.specify/scripts/bash/update-agent-context.sh claude` (rerun after plan updates to keep CLAUDE.md in sync).

*Output*: `data-model.md`, `contracts/`, `quickstart.md`, updated agent context.

## Phase 2: Task Planning Approach
**Task Generation Strategy**:
- Use `.specify/templates/tasks-template.md` as the base.
- Derive tasks from contracts (platform channel, permission flow), data model entities, and quickstart scenarios.
- Create contract test tasks marked [P] for parallel execution with data model tasks.
- Sequence tasks so tests precede implementation and native plumbing precedes Flutter UI wiring.

**Ordering Strategy**:
- Establish models and persistence before service wiring.
- Add platform channel scaffolding before UI toggle integrates it.
- Finish with widget/integration tests that validate full Mode activation flow.

**Estimated Output**: 25-30 ordered tasks in `tasks.md` when `/tasks` is executed.

## Phase 3+: Future Implementation
**Phase 3**: `/tasks` generates tasks.md using plan outputs.
**Phase 4**: Implement tasks (Flutter UI, Riverpod state, Android AccessibilityService, tests).
**Phase 5**: Validation via automated tests and manual quickstart walkthrough.

## Complexity Tracking
| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|--------------------------------------|
| *(none)* | | |

## Progress Tracking
**Phase Status**:
- [x] Phase 0: Research complete (/plan command)
- [x] Phase 1: Design complete (/plan command)
- [x] Phase 2: Task planning approach captured (/plan command)
- [ ] Phase 3: Tasks generated (/tasks command)
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS
- [x] Post-Design Constitution Check: PASS
- [x] All NEEDS CLARIFICATION resolved
- [x] Complexity deviations documented (none)

---
*Based on Constitution v1.2.0 - See `.specify/memory/constitution.md`*
