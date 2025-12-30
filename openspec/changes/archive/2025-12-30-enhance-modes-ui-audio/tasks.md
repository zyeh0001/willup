# Tasks: enhance-modes-ui-audio

**Change ID:** enhance-modes-ui-audio
**Total Tasks:** 15

## Implementation Order

Tasks are ordered to deliver incremental user-visible progress. Parallel work opportunities are marked with `[PARALLEL]`.

---

## Phase 1: Remove Type Selection Flow (1-3)

### Task 1: Remove type selection bottom sheet from Modes creation
**Priority:** P0
**Capability:** modes-creation-flow
**Dependencies:** None
**Estimated Complexity:** Simple

**Description:**
Remove the type selection bottom sheet (or modal) that appears when user taps "+" on Modes List page. Update the add button handler to navigate directly to Mode Settings page.

**Acceptance Criteria:**
- [x] Tapping "+" on Modes List navigates directly to Mode Settings page
- [x] No type selection UI is shown
- [x] Navigation passes `isCreate: true` or equivalent flag to Mode Settings

**Files to Modify:**
- `lib/features/modes/presentation/modes_page.dart` (update add button handler)
- `lib/features/modes/presentation/mode_setting_screen.dart` (remove type selection references if any)

**Validation:**
- Manual test: Tap "+" button on Modes List, verify direct navigation to Mode Settings

---

### Task 2: Default new modes to Custom type
**Priority:** P0
**Capability:** modes-creation-flow
**Dependencies:** Task 1
**Estimated Complexity:** Simple

**Description:**
Update mode creation factory method to set `type: ModeType.custom` by default. Ensure the Mode Settings page does not display type selection UI.

**Acceptance Criteria:**
- [x] New modes created via "+" button have `type: ModeType.custom`
- [x] Type segmented control is removed from Mode Settings page
- [x] Built-in modes (Sleep, Focus) retain their `type` and `isBuiltIn` flags

**Files to Modify:**
- `lib/features/modes/domain/mode_templates.dart` (update `createCustomModeDraft()`)
- `lib/features/modes/presentation/mode_setting_screen.dart` (remove type selector widget)

**Validation:**
- Unit test: Verify `createCustomModeDraft()` returns mode with `type: ModeType.custom`
- Manual test: Create new mode, save, verify type in debugger or logs

---

### Task 3: Update Mode Settings page to remove type section
**Priority:** P0
**Capability:** modes-settings-page
**Dependencies:** Task 2
**Estimated Complexity:** Simple

**Description:**
Remove the type segmented control (Pre-Sleep / Focus / Custom selector) and associated helper text from Mode Settings page UI.

**Acceptance Criteria:**
- [x] Type segmented control is completely removed from Mode Settings UI
- [x] Helper text about built-in modes is removed
- [x] Page layout adjusts cleanly without the removed section

**Files to Modify:**
- `lib/features/modes/presentation/mode_setting_screen.dart` (remove type selector widget and helper text)

**Validation:**
- Widget test: Verify type selector widget does not exist in widget tree
- Manual test: View Mode Settings page, confirm no type section appears

---

## Phase 2: Add External Music Support (4-7) [PARALLEL with Phase 3]

### Task 4: Extend Mode model to support external music source
**Priority:** P0
**Capability:** modes-audio-external
**Dependencies:** None
**Estimated Complexity:** Moderate

**Description:**
Add optional `externalMusicSource` field to Mode model. Update `toJson`, `fromJson`, and `copyWith` methods. Ensure backward compatibility (null = not using external music).

**Acceptance Criteria:**
- [x] `Mode` model has nullable `externalMusicSource` field (type: `AlarmSound?` or equivalent)
- [x] `toJson` and `fromJson` handle the new field
- [x] `copyWith` supports updating `externalMusicSource`
- [x] Existing modes deserialize correctly without the field (null default)

**Files to Modify:**
- `lib/features/modes/domain/mode.dart` (add field, update serialization methods)

**Validation:**
- Unit test: Serialize/deserialize mode with `externalMusicSource` set
- Unit test: Deserialize existing mode JSON without field (null default)

---

### Task 5: Add external music option to Mode audio settings UI
**Priority:** P0
**Capability:** modes-audio-external
**Dependencies:** Task 4
**Estimated Complexity:** Moderate

**Description:**
Update Mode Settings audio section to show three options: None/Off, White Noise, External Music Source. Reuse Sleep Timer's external music selector when "External Music Source" is selected.

**Acceptance Criteria:**
- [x] Audio settings show three radio options or similar selector
- [x] Selecting "External Music Source" opens Sleep Timer's music selector
- [x] Selection is saved to `mode.externalMusicSource`
- [x] White noise and None/Off options continue to work as before

**Files to Modify:**
- `lib/features/modes/presentation/mode_setting_screen.dart` (update audio settings section UI)
- Import `SoundPickerModal` or equivalent from Sleep Timer feature

**Validation:**
- Widget test: Verify audio options include None, White Noise, External Music
- Manual test: Select external music, save mode, verify selection persists

---

### Task 6: Implement auto-stop external music on mode session end
**Priority:** P0
**Capability:** modes-audio-external
**Dependencies:** Task 4
**Estimated Complexity:** Moderate

**Description:**
Hook into mode session end lifecycle (natural end and manual stop). Call `MediaControllerService.stopAllMedia()` when session ends and `externalMusicSource` is non-null.

**Acceptance Criteria:**
- [x] On natural session end (duration reached), external music stops if selected
- [x] On manual session stop (non-strict mode), external music stops if selected
- [x] External music stop is NOT called if white noise or no audio selected
- [x] Stop logic is resilient to errors (catch exceptions, log failures)

**Files to Modify:**
- `lib/features/modes/domain/mode_session_controller.dart` (add stop logic)
- Import `MediaControllerService` from Sleep Timer feature

**Validation:**
- Unit test: Mock `MediaControllerService.stopAllMedia()`, verify call on session end with external music
- Integration test: Start mode session with external music, end session, verify stop invoked
- Manual test: Play Spotify during mode, end session, verify music stops

---

### Task 7: Add Sleep-specific audio explanatory note
**Priority:** P1
**Capability:** modes-settings-page
**Dependencies:** Task 5
**Estimated Complexity:** Simple

**Description:**
Display an explanatory note below the audio settings section when editing Sleep mode: "Sleep mode behavior: Audio will automatically stop when the session ends."

**Acceptance Criteria:**
- [x] Note appears below audio settings when `mode.type == ModeType.preSleep`
- [x] Note does NOT appear for Focus or Custom modes
- [x] Note uses appropriate typography (caption or body2 style)

**Files to Modify:**
- `lib/features/modes/presentation/mode_setting_screen.dart` (add conditional note widget)

**Validation:**
- Widget test: Verify note appears for Sleep mode, hidden for Focus/Custom modes
- Manual test: Edit Sleep mode, confirm note appears; edit Focus mode, confirm note hidden

---

## Phase 3: UI Consistency Updates (8-11) [PARALLEL with Phase 2]

### Task 8: Extract Alarms overflow menu into shared component
**Priority:** P0
**Capability:** modes-ui-consistency
**Dependencies:** None
**Estimated Complexity:** Simple

**Description:**
Extract the three-dot overflow menu from Alarms page into a shared component in `lib/shared/widgets/`. Ensure it accepts generic menu items and callbacks.

**Acceptance Criteria:**
- [x] Shared component created (e.g., `OverflowMenuButton`) in `lib/shared/widgets/`
- [x] Component accepts `List<OverflowMenuItem>` or similar parameter
- [x] Component uses consistent styling (icon, PopupMenuButton, theme values)
- [x] Alarms page refactored to use the shared component

**Files to Modify:**
- Create `lib/shared/widgets/overflow_menu_button.dart` (new file)
- `lib/features/alarm/presentation/widgets/alarm_card.dart` (refactor to use shared component)

**Validation:**
- Widget test: Verify shared component renders menu items correctly
- Manual test: View Alarms page, confirm overflow menu works as before

---

### Task 9: Apply shared overflow menu to Modes page
**Priority:** P0
**Capability:** modes-ui-consistency
**Dependencies:** Task 8
**Estimated Complexity:** Simple

**Description:**
Replace the existing three-dot menu on Modes cards with the shared `OverflowMenuButton` component. Ensure Edit/Delete options work as before.

**Acceptance Criteria:**
- [x] Modes cards use `OverflowMenuButton` for three-dot menu
- [x] Menu visual style matches Alarms page (icon, spacing, animation)
- [x] Edit and Delete menu items navigate/trigger correctly
- [x] Default modes (Sleep, Focus) show only Edit; Custom modes show Edit + Delete

**Files to Modify:**
- `lib/features/modes/presentation/modes_page.dart` (update mode card overflow menu)

**Validation:**
- Widget test: Verify overflow menu component renders on mode cards
- Manual test: Tap three-dot menu on Modes page, compare visual style to Alarms page
- Manual test: Select Edit/Delete, verify functionality works

---

### Task 10: Update Discard Changes modal to match Start Mode modal design
**Priority:** P1
**Capability:** modes-ui-consistency
**Dependencies:** None
**Estimated Complexity:** Simple

**Description:**
Refactor the Discard Changes confirmation modal to use the same layout, typography, spacing, and button styling as the Start Mode confirmation modal.

**Acceptance Criteria:**
- [x] Discard Changes modal matches Start Mode modal layout (container, padding, corner radius)
- [x] Typography matches (title and body text styles)
- [x] "Discard" button uses red (destructive) styling
- [x] "Cancel" button uses secondary (text or non-filled) styling
- [x] Button alignment and spacing match Start Mode modal

**Files to Modify:**
- `lib/features/modes/presentation/mode_setting_screen.dart` or wherever Discard Changes modal is defined
- Reference `lib/features/modes/presentation/widgets/mode_start_confirmation_dialog.dart` for design tokens

**Validation:**
- Widget test: Verify Discard Changes modal uses matching design tokens
- Manual test: Trigger Discard Changes modal, compare side-by-side with Start Mode modal

---

### Task 11: Update overflow menu background color for consistency
**Priority:** P1
**Capability:** modes-ui-consistency
**Dependencies:** Task 9
**Estimated Complexity:** Trivial

**Description:**
Ensure the overflow menu popup uses `surfaceContainerHighest` color for better visibility against card backgrounds (as specified in requirements).

**Acceptance Criteria:**
- [x] Overflow menu popup background uses `Theme.of(context).colorScheme.surfaceContainerHighest`
- [x] Background color is consistent on both Alarms and Modes pages

**Files to Modify:**
- `lib/shared/widgets/overflow_menu_button.dart` (set `PopupMenuButton` background color)

**Validation:**
- Manual test: Open overflow menu on Alarms and Modes pages, verify background color matches

---

## Phase 4: Testing & Validation (12-15)

### Task 12: Add unit tests for external music model changes
**Priority:** P1
**Capability:** modes-audio-external
**Dependencies:** Task 4
**Estimated Complexity:** Simple

**Description:**
Write unit tests for Mode model serialization/deserialization with external music field.

**Acceptance Criteria:**
- [x] Test: Mode with `externalMusicSource` serializes and deserializes correctly
- [x] Test: Mode without `externalMusicSource` deserializes to null (backward compatibility)
- [x] Test: `copyWith` updates `externalMusicSource` correctly

**Files to Create:**
- `test/features/modes/domain/mode_external_music_test.dart` (new file)

**Validation:**
- Run `flutter test test/features/modes/domain/mode_external_music_test.dart`
- All tests pass

---

### Task 13: Add widget tests for audio settings UI
**Priority:** P1
**Capability:** modes-audio-external, modes-settings-page
**Dependencies:** Task 5, Task 7
**Estimated Complexity:** Moderate

**Description:**
Write widget tests to verify audio settings UI shows external music option and Sleep-specific explanatory note.

**Acceptance Criteria:**
- [x] Test: Audio settings show None, White Noise, External Music options
- [x] Test: Sleep mode shows explanatory note below audio settings
- [x] Test: Focus and Custom modes do NOT show explanatory note

**Files to Create:**
- `test/features/modes/presentation/mode_settings_audio_test.dart` (new file)

**Validation:**
- Run `flutter test test/features/modes/presentation/mode_settings_audio_test.dart`
- All tests pass

---

### Task 14: Add integration test for external music auto-stop
**Priority:** P1
**Capability:** modes-audio-external
**Dependencies:** Task 6
**Estimated Complexity:** Moderate

**Description:**
Write integration test to verify external music stops when mode session ends (natural and manual stop paths).

**Acceptance Criteria:**
- [x] Test: Mode session with external music calls `MediaControllerService.stopAllMedia()` on natural end
- [x] Test: Mode session with external music calls `MediaControllerService.stopAllMedia()` on manual stop
- [x] Test: Mode session without external music does NOT call `MediaControllerService.stopAllMedia()`

**Files to Create:**
- `test/features/modes/integration/mode_external_music_stop_test.dart` (new file)

**Validation:**
- Run `flutter test test/features/modes/integration/mode_external_music_stop_test.dart`
- All tests pass

---

### Task 15: Manual end-to-end validation
**Priority:** P0
**Capability:** All
**Dependencies:** All previous tasks
**Estimated Complexity:** Simple

**Description:**
Perform manual end-to-end testing to validate all changes work together.

**Acceptance Criteria:**
- [x] Create new mode: no type selection, defaults to Custom, external music available
- [x] Edit Sleep mode: name locked, external music available, explanatory note appears
- [x] Edit Focus mode: name locked, external music available, no explanatory note
- [x] Edit Custom mode: name editable, external music available, no explanatory note
- [x] Start mode with external music, end session, verify music stops
- [x] Three-dot menu on Modes cards matches Alarms page visually
- [x] Discard Changes modal matches Start Mode modal design

**Validation:**
- Manual testing checklist completed
- No regressions found in existing mode functionality

---

## Summary

**Phase 1 (Tasks 1-3):** Remove type selection flow, default new modes to Custom
**Phase 2 (Tasks 4-7):** Add external music support, auto-stop logic, Sleep note
**Phase 3 (Tasks 8-11):** Unify overflow menu, modal design consistency
**Phase 4 (Tasks 12-15):** Testing and validation

**Parallel Work:**
- Phase 2 and Phase 3 can be worked on in parallel (no dependencies between them)

**Critical Path:**
- Task 1 → Task 2 → Task 3 (type selection removal)
- Task 4 → Task 5 → Task 6 → Task 7 (external music)
- Task 8 → Task 9 → Task 11 (UI consistency)
