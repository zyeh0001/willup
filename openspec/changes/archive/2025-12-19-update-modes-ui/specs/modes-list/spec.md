# Modes List UI Specification Deltas

## ADDED Requirements

### Requirement: Mode Card Tap to Start
The system SHALL allow users to start a mode by tapping the mode card, displaying a confirmation modal with mode details.

#### Scenario: User taps mode card to start
- **GIVEN** the user is on the Modes List page
- **AND** a mode card is displayed
- **WHEN** the user taps anywhere on the mode card
- **THEN** a confirmation modal must appear
- **AND** the modal title must be "Start <Mode Name>?"
- **AND** the modal must display the mode duration (e.g., "Runs for 90 minutes")
- **AND** the modal must display the calculated end time (e.g., "Ends at 10:30 PM")
- **AND** the modal must have a "Start Mode" primary button
- **AND** the modal must have a "Cancel" secondary button

#### Scenario: Starting mode with strict mode enabled
- **GIVEN** a mode has strict mode enabled
- **WHEN** the user taps the mode card
- **THEN** the confirmation modal must appear
- **AND** the modal must display a red warning note
- **AND** the warning must read: "⚠️ This is a strict mode. It cannot be paused or stopped once started."

#### Scenario: User confirms mode start
- **GIVEN** the confirmation modal is displayed
- **WHEN** the user taps "Start Mode"
- **THEN** the mode must start immediately
- **AND** the user must be navigated to the Mode Session screen

#### Scenario: User cancels mode start
- **GIVEN** the confirmation modal is displayed
- **WHEN** the user taps "Cancel"
- **THEN** the modal must close
- **AND** the user must remain on the Modes List page
- **AND** the mode must not start

#### Scenario: User taps mode card when session already active
- **GIVEN** a mode session is currently active
- **WHEN** the user taps any mode card
- **THEN** the system must show a snackbar message "An active session is already running. active"
- **AND** the confirmation modal must NOT appear
- **AND** the new mode must not start
- **AND** the active session must continue running

### Requirement: Three-Dot Settings Menu
The system SHALL provide a three-dot menu on each mode card for accessing settings and delete actions.

#### Scenario: Three-dot menu on default modes
- **GIVEN** a mode is a default mode (Pre-sleep or Focus)
- **WHEN** the mode card is displayed
- **THEN** a three-dot (⋮) settings icon must appear on the card
- **AND** the icon style must match the alarms page settings icon
- **WHEN** the user taps the three-dot icon
- **THEN** a popup menu must appear
- **AND** the menu must contain only an "Edit" option

#### Scenario: Three-dot menu on custom modes
- **GIVEN** a mode is a custom mode
- **WHEN** the mode card is displayed
- **THEN** a three-dot (⋮) settings icon must appear on the card
- **WHEN** the user taps the three-dot icon
- **THEN** a popup menu must appear
- **AND** the menu must contain an "Edit" option
- **AND** the menu must contain a "Delete" option

#### Scenario: User selects Edit from menu on custom mode
- **GIVEN** a custom mode's three-dot menu is open
- **WHEN** the user taps "Edit"
- **THEN** the Mode Settings page must open for that mode
- **AND** the user can modify all mode settings including the name
- **AND** the popup menu must close

#### Scenario: User selects Edit from menu on default mode
- **GIVEN** a default mode's (Sleep or Focus) three-dot menu is open
- **WHEN** the user taps "Edit"
- **THEN** the Mode Settings page must open for that mode
- **AND** the user can modify duration, schedule, white noise, app blocking, DND, and strict mode settings
- **AND** the mode name field must be read-only or hidden
- **AND** the popup menu must close

#### Scenario: User selects Delete from menu
- **GIVEN** a mode's three-dot menu is open
- **WHEN** the user taps "Delete"
- **THEN** a delete confirmation dialog must appear
- **AND** the popup menu must close

### Requirement: Mode Card Information Display
The system SHALL display mode card information according to whether the mode has a schedule configured.

#### Scenario: Scheduled mode display
- **GIVEN** a mode has a schedule configured
- **AND** the schedule is enabled
- **WHEN** the mode card is displayed
- **THEN** the card must show active days (e.g., M T W T F S S)
- **AND** active days must be highlighted
- **AND** the card must show the mode duration (e.g., "90 min")
- **AND** the card must NOT display text like "Schedule On" or "Schedule Off"

#### Scenario: Non-scheduled mode display
- **GIVEN** a mode does NOT have a schedule configured
- **OR** the schedule is disabled
- **WHEN** the mode card is displayed
- **THEN** the card must show only the mode duration (e.g., "60 min")
- **AND** the card must NOT display any schedule-related text
- **AND** the card must NOT display day indicators

#### Scenario: Mode card with disabled schedule
- **GIVEN** a mode has a schedule configured
- **BUT** the schedule is disabled
- **WHEN** the mode card is displayed
- **THEN** the card must display only the duration
- **AND** the card must NOT show the MTWTFSS day indicators
- **AND** the card must NOT display schedule time

## REMOVED Requirements

### Requirement: Quick Start Section Removed
The Quick Start section must be removed from the Modes List page as mode cards now provide direct tap-to-start functionality.

#### Scenario: Quick Start section removed
- **GIVEN** the user is on the Modes List page
- **WHEN** the page loads
- **THEN** no Quick Start section must be visible
- **AND** no Quick Start dropdown selector must be present
- **AND** no Quick Start "Start" button must be present

### Requirement: Schedule Toggle Removed from Mode Cards
Schedule enable/disable toggles must be removed from mode cards and managed exclusively through the Mode Settings page.

#### Scenario: Schedule toggle removed from cards
- **GIVEN** the user is viewing a mode card
- **WHEN** the card is displayed
- **THEN** no schedule toggle switch must be visible on the card
- **AND** schedule status must be indicated only through visual cues (day indicators, duration display)

#### Scenario: Schedule management in settings only
- **GIVEN** a user wants to enable or disable a mode's schedule
- **THEN** the user must open the Mode Settings page
- **AND** modify the schedule configuration there
- **AND** the change must not be possible from the Modes List page

## MODIFIED Requirements

### Requirement: Mode Card Layout Updated
Mode cards SHALL be updated to support tap-to-start interaction with a three-dot menu for settings access, replacing the previous toggle-based design.

#### Scenario: Mode card visual structure
- **GIVEN** a mode card is displayed
- **THEN** the card must show:
  - Mode icon (left side)
  - Mode name (primary text)
  - Mode duration and features subtitle (e.g., "90 min • White noise")
  - MTWTFSS day indicators (for scheduled modes with enabled schedules)
  - Three-dot settings menu icon (top right)
  - "Active" badge (if mode session is running)
- **AND** the card must NOT show:
  - Schedule toggle switch
  - "Schedule On/Off" text labels
  - Quick Start button or controls

#### Scenario: Mode card maintains active state indicator
- **GIVEN** a mode session is currently active
- **WHEN** the corresponding mode card is displayed
- **THEN** the card must show an "Active" badge
- **AND** the card border must be highlighted
- **AND** tapping the card must still show the start confirmation (existing session handling applies)
