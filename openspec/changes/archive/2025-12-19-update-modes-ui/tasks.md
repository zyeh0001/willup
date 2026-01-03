# Tasks: Update Modes UI

## Implementation Checklist

### Phase 1: Remove Old UI Elements

- [x] Remove Quick Start section from `ModesPage`
  - [x] Delete `_buildQuickStartSection()` method
  - [x] Delete `_quickStartModeId` state variable
  - [x] Delete `_selectedQuickStartMode()` method
  - [x] Delete `_startQuickStartMode()` method
  - [x] Remove Quick Start section from `_buildModesList()` widget tree
  - [x] Remove "Quick Start" explanation text from Schedules section

- [x] Remove schedule toggle from `_ModeListTile` widget
  - [x] Remove `Switch.adaptive` widget from schedule row
  - [x] Remove `onScheduleToggle` callback parameter
  - [x] Remove `scheduleEnabled` parameter usage in toggle
  - [x] Remove `_onScheduleToggle()` method from `ModesPage`

- [x] Update schedule label display logic
  - [x] Remove "Schedule off" text from `_scheduleLabel()` method
  - [x] Modify display to show only relevant info (days + time OR duration only)

### Phase 2: Add Three-Dot Menu

- [x] Add three-dot menu to `_ModeListTile`
  - [x] Add `PopupMenuButton` to card header row
  - [x] Position menu icon in top-right of card
  - [x] Style menu icon to match alarms page settings icon
  - [x] Determine mode type (default vs custom) based on `mode.isBuiltIn` or `mode.type`

- [x] Implement menu options logic
  - [x] For default modes (Pre-sleep, Focus): show only "Edit" option
  - [x] For custom modes: show both "Edit" and "Delete" options
  - [x] Wire "Edit" option to open Mode Settings page
  - [x] Wire "Delete" option to existing `_deleteMode()` method (custom modes only)

### Phase 3: Implement Card Tap to Start

- [x] Update `_ModeListTile` tap behavior
  - [x] Change `onTap` callback purpose from "open settings" to "start mode"
  - [x] Remove existing navigation to edit page from card tap
  - [x] Add new callback parameter for starting mode (e.g., `onStartMode`)

- [x] Add card tap handler in `ModesPage`
  - [x] Create `_onModeCardTap(Mode mode)` method
  - [x] Check if An active session is already running. active using `modeSessionControllerProvider`
  - [x] If session active: show snackbar "An active session is already running. active" and return early
  - [x] If no session: show `ModeStartConfirmationDialog` with `quickStart` variant
  - [x] Handle confirmation result (true = start, false = cancel)
  - [x] Reuse existing `_startMode()` logic on confirmation

- [x] Update `_ModeListTile` callback wiring
  - [x] Pass `_onModeCardTap` as the card's `onTap` handler
  - [x] Ensure three-dot menu "Edit" navigates to settings page for all modes
  - [x] Note: Mode Settings page should enforce read-only name for default modes

### Phase 4: Update Confirmation Modal

- [x] Review `ModeStartConfirmationDialog` widget
  - [x] Ensure modal shows mode name in title ("Start <Mode Name>?")
  - [x] Ensure modal shows duration text (e.g., "Runs for 90 minutes")
  - [x] Ensure modal shows calculated end time (e.g., "Ends at 10:30 PM")
  - [x] Ensure modal shows strict mode warning when applicable

- [x] Add end time calculation helper
  - [x] Create utility function to calculate end time from current time + duration
  - [x] Format end time as readable string (e.g., "10:30 PM")
  - [x] Pass calculated end time to confirmation dialog

- [x] Verify strict mode warning display
  - [x] Ensure warning appears prominently when `mode.strictMode == true`
  - [x] Design warning with clear visual treatment (icon + message, prominent styling)
  - [x] Ensure warning clearly communicates that session cannot be paused or stopped
  - [x] Suggested text: "⚠️ This is a strict mode. It cannot be paused or stopped once started."

### Phase 5: Update Card Information Display

- [x] Update `_ModeListTile` schedule display logic
  - [x] Show MTWTFSS day indicators + time only when schedule is enabled
  - [x] Hide day indicators when schedule is disabled
  - [x] Show only duration when schedule is disabled or not configured

- [x] Update `_scheduleLabel()` method
  - [x] Return empty string or duration-only text when schedule disabled
  - [x] Remove "Schedule off" text completely
  - [x] Ensure day indicators controlled separately (already in `_ScheduleDaysIndicator`)

- [x] Update `_subtitleForMode()` method
  - [x] Verify it shows duration + optional features (e.g., "90 min • White noise")
  - [x] Ensure it doesn't duplicate schedule information

### Phase 6: Testing & Validation

- [ ] Manual testing
  - [ ] Test tapping mode card shows confirmation modal (when no active session)
  - [ ] Test tapping mode card shows snackbar when session already active
  - [ ] Test confirmation modal displays correct duration and end time
  - [ ] Test strict mode warning appears prominently for strict modes
  - [ ] Test "Start Mode" button starts the mode and navigates to session
  - [ ] Test "Cancel" button closes modal without starting mode
  - [ ] Test three-dot menu appears on all mode cards
  - [ ] Test default modes show only "Edit" in menu
  - [ ] Test custom modes show both "Edit" and "Delete" in menu
  - [ ] Test "Edit" option opens Mode Settings page for all modes
  - [ ] Test default modes have read-only/hidden name field in settings
  - [ ] Test custom modes can change name in settings
  - [ ] Test "Delete" option shows delete confirmation (custom modes only)
  - [ ] Test scheduled modes show MTWTFSS indicators + time (when enabled)
  - [ ] Test non-scheduled modes show only duration
  - [ ] Test disabled schedule modes show only duration (completely hide schedule UI)

- [ ] Regression testing
  - [ ] Verify mode scheduling still works (notifications fire at scheduled time)
  - [ ] Verify mode sessions run correctly after starting from card
  - [ ] Verify active mode indicator still shows on cards
  - [ ] Verify mode deletion still works correctly
  - [ ] Verify Mode Settings page still works for creating/editing modes
  - [ ] Verify permission flow still works correctly
  - [ ] Verify active session conflicts handled correctly

- [x] Code cleanup
  - [x] Remove unused imports (if any)
  - [x] Remove unused methods and state variables
  - [x] Update comments to reflect new behavior
  - [x] Run `dart format .`
  - [x] Run `flutter analyze` and fix any issues

## Dependencies

- Existing `ModeStartConfirmationDialog` widget (already implemented)
- Existing `_startMode()` logic in `ModesPage` (already implemented)
- Existing `_deleteMode()` logic in `ModesPage` (already implemented)
- Existing `_openMode()` navigation logic (already implemented)

## Notes

- This is a **UI-only change** - no data model modifications required
- All existing mode functionality (scheduling, execution, sessions) must continue working
- Focus on removing complexity from the Modes List page while maintaining feature parity
- Ensure visual consistency with alarms page (three-dot menu styling)

### Important Implementation Details

1. **Active Session Handling**: Before showing confirmation modal, check `modeSessionControllerProvider.isActive` and show snackbar if true
2. **Default Mode Edit Restrictions**: Mode Settings page should check `mode.type` or `mode.isBuiltIn` and make name field read-only/hidden for Pre-sleep and Focus modes
3. **Schedule Display Logic**: When `mode.schedule.enabled == false`, hide MTWTFSS indicators and time completely (not just gray them out)
4. **Strict Mode Warning**: Design freedom for visual style - use prominent colors, icons, and spacing to ensure user attention
