# Tasks: App Blocker for Modes

**Input**: Design documents from `/specs/003-build-an-app/`
**Prerequisites**: plan.md (required), research.md, data-model.md, contracts/

## Phase 3.1: Setup
- [X] T001 Run dependency sync and code generation at repo root (`/mnt/c/Users/YEH/Desktop/Side Project/willup`): `flutter pub get` then `dart run build_runner build --delete-conflicting-outputs`.
- [X] T002 Prepare project scaffolding for App Blocker feature by creating directories `lib/features/modes/presentation/app_blocker/`, `test/features/modes/app_blocker/`, `android/app/src/main/kotlin/com/example/willup/appblocker/`, and `android/app/src/main/res/xml/`.

## Phase 3.2: Tests First (TDD) [WARNING: MUST COMPLETE BEFORE 3.3]
**CRITICAL: These tests MUST be written and MUST FAIL before ANY implementation**
- [X] T003 [P] Add platform channel contract test in `test/features/modes/app_blocker/contracts/app_blocker_platform_contract_test.dart` covering initialize/update/stop/request flows.
- [X] T004 [P] Add permission onboarding flow contract test in `test/features/modes/app_blocker/contracts/permission_onboarding_flow_test.dart` validating step order and retry messaging.
- [X] T005 [P] Add integration test for blocked app redirect in `test/features/modes/app_blocker/integration/blocked_app_redirect_test.dart`.
- [X] T006 [P] Add integration test for blocked website interception in `test/features/modes/app_blocker/integration/blocked_website_redirect_test.dart`.
- [X] T007 [P] Add integration test for first-time permission gating in `test/features/modes/app_blocker/integration/permission_onboarding_block_test.dart`.
- [X] T008 [P] Add integration test for split-screen/pop-up soft block handling in `test/features/modes/app_blocker/integration/multi_window_block_test.dart`.
- [X] T009 [P] Add widget test for App Blocker picker search/categories UI in `test/features/modes/app_blocker/widget/app_blocker_picker_test.dart`.

## Phase 3.3: Core Implementation (ONLY after tests are failing)
- [X] T010 [P] Create `AppBlockerSettings` model with JSON/Hive annotations in `lib/features/modes/domain/app_blocker_settings.dart`.
- [X] T011 [P] Create `BlockedTarget` model with helpers for apps/websites in `lib/features/modes/domain/blocked_target.dart`.
- [X] T012 [P] Create `PermissionSnapshot` value object in `lib/features/modes/domain/permission_snapshot.dart`.
- [X] T013 [P] Create `BlockAttemptLog` model for analytics in `lib/features/modes/domain/block_attempt_log.dart`.
- [X] T014 Update `lib/features/modes/domain/mode.dart` to embed `AppBlockerSettings`, include serialization, and enforce enabled-with-selection validation.
- [X] T015 Update `lib/features/modes/domain/mode_templates.dart` to seed default website targets and toggle defaults.
- [X] T016 Implement Hive-backed store for blocked targets and logs in `lib/features/modes/data/app_blocker_store.dart`.
- [X] T017 Refactor `lib/features/modes/data/modes_repository.dart` to persist `AppBlockerSettings`, hydrate `BlockedTarget` lists, and flush changes via `AppBlockerStore`.
- [X] T018 Implement method/event channel bridge in `lib/core/services/app_blocker_channel.dart` (wraps `com.willup.app_blocker/service` calls).
- [X] T019 Add `AppBlockerSessionManager` to orchestrate start/stop and log batching in `lib/features/modes/domain/app_blocker_session_manager.dart`.
- [X] T020 Implement Riverpod controller/providers for App Blocker state in `lib/features/modes/presentation/app_blocker/app_blocker_controller.dart`.
- [X] T021 Update `lib/features/modes/presentation/mode_setting_screen.dart` to surface App Blocker row, toggle, and summary state via controller.
- [X] T022 Build App Blocker picker screen with search, categories, and checkbox selection in `lib/features/modes/presentation/app_blocker/app_blocker_picker_screen.dart`.
- [X] T023 Register picker route and navigation wiring in `lib/app/router.dart`.
- [X] T024 Implement permission onboarding flow UI/state machine in `lib/features/modes/presentation/app_blocker/permission_onboarding_flow.dart`.
- [X] T025 Wire permission onboarding triggers and success handling inside `app_blocker_controller.dart` and picker screen interactions.
- [X] T026 Integrate App Blocker session handling into `lib/features/modes/presentation/mode_session_screen.dart`, responding to block events and redirecting to session overlay.
- [X] T027 Invoke `AppBlockerSessionManager` for quick start flows in `lib/features/modes/presentation/modes_page.dart`.
- [X] T028 Ensure scheduled activations trigger App Blocker session start/stop in `lib/features/modes/presentation/mode_schedule_screen.dart` (or equivalent scheduler entry point).

## Android Native Integration
- [X] T029 Create `AppBlockerAccessibilityService` handling Accessibility events, UsageEvents lookups, and multi-window detection in `android/app/src/main/kotlin/com/example/willup/appblocker/AppBlockerAccessibilityService.kt`.
- [X] T030 Implement URL/domain inspection helpers in `android/app/src/main/kotlin/com/example/willup/appblocker/WebNavigationInspector.kt`.
- [X] T031 Implement permission intent navigator and result callbacks in `android/app/src/main/kotlin/com/example/willup/appblocker/PermissionNavigator.kt`.
- [X] T032 Extend `android/app/src/main/kotlin/com/example/willup/MainActivity.kt` to register the method/event channels and forward permission intents.
- [X] T033 Update `android/app/src/main/AndroidManifest.xml` with service declaration, required permissions, and meta-data.
- [X] T034 Add AccessibilityService config `android/app/src/main/res/xml/app_blocker_service.xml` describing capabilities and flags (retrieve window content, view ids).

## Phase 3.4: Integration & Persistence
- [X] T035 Persist `BlockAttemptLog` batches and expose analytics hooks in `lib/features/modes/data/app_blocker_store.dart`.
- [X] T036 Connect `AppBlockerSessionManager` lifecycle to Hive flush and notification handling in `lib/features/modes/domain/app_blocker_session_manager.dart`.
- [X] T037 Emit telemetry events for permission outcomes and block attempts in `lib/features/modes/presentation/app_blocker/app_blocker_controller.dart`.

## Phase 3.5: Polish & Verification
- [X] T038 [P] Add unit tests for session manager and store behaviors in `test/features/modes/app_blocker/unit/app_blocker_session_manager_test.dart`.
- [X] T039 [P] Add widget tests for permission onboarding flow branching in `test/features/modes/app_blocker/widget/permission_onboarding_flow_test.dart`.
- [X] T040 [P] Update `README.md` App Blocker section with setup steps and permissions guidance.
- [ ] T041 Run final verification: `flutter analyze`, `flutter test`, and manual quickstart from `specs/003-build-an-app/quickstart.md`.

## Dependencies
- T002 depends on T001.
- Tests T003-T009 must complete before implementation tasks T010 onward.
- T014 requires models from T010-T013.
- T017 depends on T016 and T014.
- T019 depends on T017 and T018.
- T020 depends on T019 and T014.
- T021-T028 depend on controller/provider work in T020.
- Android tasks T029-T034 depend on T002 scaffolding.
- T035-T037 depend on store/session manager tasks (T016-T020, T026-T028).
- Polish tasks T038-T041 run after all prior tasks.

## Parallel Execution Examples
```
# Example: run contract and integration tests in parallel
Task.run("T003 Add platform channel contract test in test/features/modes/app_blocker/contracts/app_blocker_platform_contract_test.dart")
Task.run("T004 Add permission onboarding flow contract test in test/features/modes/app_blocker/contracts/permission_onboarding_flow_test.dart")
Task.run("T005 Add integration test for blocked app redirect in test/features/modes/app_blocker/integration/blocked_app_redirect_test.dart")
Task.run("T006 Add integration test for blocked website interception in test/features/modes/app_blocker/integration/blocked_website_redirect_test.dart")

# Example: parallel model creation
Task.run("T010 Create AppBlockerSettings model in lib/features/modes/domain/app_blocker_settings.dart")
Task.run("T011 Create BlockedTarget model in lib/features/modes/domain/blocked_target.dart")
Task.run("T012 Create PermissionSnapshot value object in lib/features/modes/domain/permission_snapshot.dart")
Task.run("T013 Create BlockAttemptLog model in lib/features/modes/domain/block_attempt_log.dart")

# Example: polish phase parallelization
Task.run("T038 Add unit tests for session manager in test/features/modes/app_blocker/unit/app_blocker_session_manager_test.dart")
Task.run("T039 Add widget tests for permission onboarding flow in test/features/modes/app_blocker/widget/permission_onboarding_flow_test.dart")
Task.run("T040 Update README.md App Blocker section with permissions guidance")
```

## Notes
- [P] tasks operate on different files and can run concurrently once dependencies are satisfied.
- Ensure all tests written in Phase 3.2 are executed and failing before implementation work begins.
- Maintain feature-first organization inside `lib/features/modes/` and keep native code scoped under `android/app/src/main/kotlin/com/example/willup/appblocker/`.
- Document any deviations from the constitution in the plan before implementation if new constraints emerge.
