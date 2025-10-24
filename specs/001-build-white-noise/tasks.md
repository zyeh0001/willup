# Tasks: White Noise Session Playback

**Input**: Design documents from `/specs/001-build-white-noise/`  
**Prerequisites**: `plan.md`, `research.md`, `data-model.md`, `contracts/white-noise-playback.md`, `quickstart.md`

## Phase 3.1 — Setup & Tooling
- [x] **T001** Ensure dependencies current: run `flutter pub get` and `dart run build_runner build --delete-conflicting-outputs` (repo root)
- [x] **T002** Verify `just_audio`, `shared_preferences`, `flutter_riverpod` versions meet plan expectations; update `pubspec.yaml` comments if mismatched (repo root, `pubspec.yaml`)

## Phase 3.2 — Tests First (TDD)
- [x] **T003 [P]** Add domain controller tests describing auto-play, pause/resume, lifecycle persistence, and session-only overrides in `test/features/modes/domain/white_noise_playback_controller_test.dart`
- [x] **T004 [P]** Add widget tests verifying Play/Pause button states, picker tap routing, and disabled UI in `test/features/modes/presentation/white_noise_control_card_test.dart`
- [x] **T005 [P]** Add integration test covering ModeSessionScreen + playback controller wiring (auto-start, background/foreground, stop teardown) in `test/features/modes/integration/mode_session_white_noise_test.dart`

## Phase 3.3 — Core Implementation
- [x] **T006** Create `lib/features/modes/providers/white_noise_playback_provider.dart` to expose a scoped Riverpod controller for playback state
- [x] **T007** Implement `WhiteNoisePlaybackController` in `lib/features/modes/domain/white_noise_playback_controller.dart` (state machine, just_audio management, lifecycle observer hooks)
- [x] **T008** Wire per-session override + selection handling inside controller (maintain in-memory override, reset on stop) in same file as T007
- [x] **T009** Update `lib/features/modes/domain/mode_session_controller.dart` to invoke `prepareFromMode`, relay lifecycle changes, and ensure `stop()` calls `stopAndReset()` before clearing session
- [x] **T010** Add provider wiring to `lib/features/modes/presentation/mode_session_screen.dart` so the screen listens to playback state and rebuilds on changes
- [x] **T011** Create `lib/features/modes/presentation/widgets/white_noise_control_card.dart` encapsulating UI: Play/Pause buttons, status text, tap-to-open picker behavior
- [x] **T012** Replace existing white-noise `OptionCard` usage in `mode_session_screen.dart` with the new control card, ensuring layout parity (no design overhaul)
- [x] **T013** Update `lib/shared/widgets/sound_picker_modal.dart` (if needed) to support session-only selection callback to the playback controller without persisting to Mode settings

## Phase 3.4 — Integration & Lifecycle
- [x] **T014** Add `AppLifecycleListener` hookup (likely in `ModeSessionScreen` or a scoped widget) that forwards lifecycle events to the playback controller provider
- [x] **T015** Ensure background playback uses `AudioSession` configuration (set to `AudioSessionConfiguration.music()`) within controller initialization
- [x] **T016** Implement automatic stop hooks when sessions end (controller + UI) and verify white noise halts when Mode toggles white noise off mid-session

## Phase 3.5 — Polish & Validation
- [x] **T017 [P]** Update `CLAUDE.md` “Recent Changes” + tech stack sections to mention the new playback controller patterns
- [x] **T018 [P]** Document manual validation steps/results in `specs/001-build-white-noise/quickstart.md` once testing passes (append “Validation Log” section)
- [x] **T019** Run `flutter analyze` and `flutter test` to confirm lint + tests green; capture results in PR notes (analysis currently reports legacy `avoid_print` warnings in existing files)

## Dependencies & Parallelism
- T001→T002 precede all other tasks.
- Tests (T003–T005) must exist and fail before implementing T006+.
- T006 and T007 share files; execute sequentially.
- T011 depends on T006–T010 for provider/state availability.
- T014–T016 depend on T007–T013.
- [P] tasks operate on separate files: T003–T005 can run in parallel; T017–T018 can run together after core integration.

## Parallel Execution Examples
```
# Parallel test authoring (after setup completes)
/task "Implement domain controller tests (T003)" \
       "Write widget tests for white noise card (T004)" \
       "Author integration test for Mode session playback (T005)"

# Parallel polish
/task "Refresh CLAUDE.md context (T017)" \
       "Append validation log to quickstart.md (T018)"
```
