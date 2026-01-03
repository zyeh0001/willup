# Proposal: Update Modes UI

## Why

The current Modes feature UI has usability issues that create confusion between starting modes and configuring them. Users need to take multiple steps to start a mode (navigate to Quick Start section, select from dropdown, click Start button), while accidental configuration changes (via schedule toggles) happen too easily with a single tap. This inverted priority makes the primary action (starting a mode) cumbersome while risky actions (toggling schedules) are too accessible.

## What Changes

- Remove Quick Start section entirely from Modes List page
- Remove schedule toggle switches from all mode cards
- Make mode cards tap-to-start with confirmation modal showing duration, end time, and strict mode warnings
- Add three-dot menu to each card for accessing Edit/Delete options
- Default modes (Sleep, Focus) show only "Edit" option; custom modes show "Edit" and "Delete"
- Update mode card information display to show MTWTFSS day indicators + time for enabled schedules, or duration only for disabled/non-scheduled modes
- Prevent starting new mode when session already active (show snackbar)
- Enforce read-only name field for default modes in Mode Settings page

## Motivation

The current Modes feature UI has usability issues that create confusion between starting modes and configuring them. Users have expressed confusion about:

1. **Quick Start section** - Takes up significant space and duplicates functionality
2. **Schedule toggles on cards** - Makes configuration changes too easy to trigger accidentally
3. **Card tap behavior** - Currently opens settings instead of starting the mode
4. **Settings access** - No clear way to access settings from cards (default modes can't be edited)

These issues lead to a poor user experience where the primary action (starting a mode) requires multiple steps while configuration changes happen too easily.

## Goals

1. Make mode cards **action-first** - tapping a card should start the mode
2. Simplify the UI by removing the Quick Start section
3. Move schedule enable/disable to settings page only (prevent accidental changes)
4. Add three-dot menu for accessing Edit/Delete options
5. Improve mode card information display to show relevant scheduling info
6. Add confirmation modal with strict mode warnings before starting modes

## Scope

This change affects:
- **Modes List Page** (`lib/features/modes/presentation/modes_page.dart`)
- **Mode Card UI** (`_ModeListTile` widget)
- **Mode Start Flow** (card tap → confirmation → start)

This change does NOT affect:
- Mode scheduling logic
- Mode session functionality
- Mode settings/configuration page
- Any mode execution behavior
- Data models or persistence

## Impact

### User-Facing Changes

**Removed:**
- Quick Start section at top of modes list
- Schedule toggle switches on mode cards
- "Schedule On/Off" text labels on cards

**Added:**
- Tap mode card to start (with confirmation modal)
- Three-dot menu on each card for Edit/Delete
- Confirmation modal showing duration, end time, and strict mode warning
- Cleaner card display with MTWTFSS day indicators and duration

**Changed:**
- Settings icon menu now shows "Edit" only for default modes (Sleep, Focus)
- Settings icon menu shows "Edit" and "Delete" for custom modes
- Schedule can only be enabled/disabled from Mode Settings page
- Mode cards show active days + duration (for scheduled) or just duration (for non-scheduled)

### Developer Impact

- Medium refactoring of `ModesPage` and `_ModeListTile` widgets
- No data model changes required
- No breaking changes to existing mode functionality
- Existing confirmation dialog will be reused/enhanced

## Dependencies

- Depends on existing `ModeStartConfirmationDialog` widget
- Depends on existing mode start service logic
- No new packages or external dependencies required

## Design Decisions

### Active Session Conflict Behavior
When a mode session is already active and user taps another mode card:
- Show snackbar: "An active session is already running. active"
- Prevent starting new mode
- Keep current behavior unchanged

### Default Mode Edit Permissions
Default modes (Sleep, Focus) can be edited with the following constraints:
- **Cannot change:** Mode name (protected identifier)
- **Can change:** Duration, schedule, white noise, app blocking, DND, strict mode, and all other settings

### Strict Mode Warning Design
Strict mode warning in confirmation modal should:
- Clearly communicate that the session cannot be paused or stopped
- Use prominent visual treatment (implementation has design flexibility)
- Display warning icon (⚠️) with message
- Ensure user awareness before starting

### Default Mode Deletion
- Default modes cannot be deleted via UI (no Delete option in menu)
- UI-level prevention is sufficient (no additional backend validation required)

### Disabled Schedule Display
When a mode has a schedule configured but disabled:
- Completely hide all schedule-related UI (days, time indicators)
- Show only duration
- No visual hint that a schedule exists

## Open Questions

None - requirements are clear and detailed.

## Success Criteria

- [ ] Users can tap a mode card to see start confirmation modal
- [ ] Confirmation modal shows mode name, duration, end time, and strict mode warning (if applicable)
- [ ] Quick Start section is completely removed
- [ ] Schedule toggle switches removed from all mode cards
- [ ] Three-dot menu appears on all mode cards
- [ ] Default modes (Sleep, Focus) show only "Edit" option in menu
- [ ] Custom modes show "Edit" and "Delete" options in menu
- [ ] Mode cards display clean schedule info (MTWTFSS + time for scheduled, duration only for non-scheduled)
- [ ] All existing mode functionality continues to work unchanged
- [ ] No regressions in mode scheduling, execution, or session management
