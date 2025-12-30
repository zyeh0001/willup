# Capability: modes-settings-page

**Scope:** Modes Settings Page Updates
**Type:** New Capability
**Related Capabilities:** modes-creation-flow, modes-audio-external

## Overview

Defines the Mode Settings page UI without type selection, with external music audio option, and Sleep-specific explanatory note about audio auto-stop behavior.

## ADDED Requirements

### Requirement: Audio Settings Section

The audio settings section SHALL support white noise, external music, and none/off options for all mode types.

**Priority:** P0
**Rationale:** Extends audio capabilities beyond white noise; reuses Sleep Timer integration

#### Scenario: Audio options include external music

**Given** user is editing any mode (Sleep, Focus, Custom)
**When** user views the audio settings section
**Then** available options are:
  - None / Off
  - White Noise (with sound picker and volume control)
  - External Music Source (with selector matching Sleep Timer)

#### Scenario: White noise configuration remains unchanged

**Given** user selects "White Noise" as audio option
**When** user configures white noise settings
**Then** the existing white noise sound picker and volume controls function as before
**And** no regressions occur in white noise playback

#### Scenario: External music configuration opens selector

**Given** user selects "External Music Source" as audio option
**When** the selection is confirmed
**Then** the same external music selector used in Sleep Timer is presented
**And** user can choose from available external music sources

### Requirement: Sleep-Specific Audio Explanatory Note

When editing Sleep mode, an explanatory note SHALL appear below the audio settings to inform users of auto-stop behavior.

**Priority:** P1
**Rationale:** Transparency about Sleep mode's unique audio behavior

#### Scenario: Sleep mode shows audio explanatory note

**Given** user is editing Sleep mode
**When** user views the audio settings section
**Then** a note appears below the audio selector
**And** the note text reads: "Sleep mode behavior: Audio will automatically stop when the session ends."

#### Scenario: Focus mode does not show audio explanatory note

**Given** user is editing Focus mode
**When** user views the audio settings section
**Then** no explanatory note appears below the audio selector

#### Scenario: Custom mode does not show audio explanatory note

**Given** user is editing a custom mode
**When** user views the audio settings section
**Then** no explanatory note appears below the audio selector

### Requirement: Built-In Mode Name Locking

Built-in modes (Sleep, Focus) SHALL have locked/read-only name fields.

**Priority:** P0
**Rationale:** Prevents confusion by maintaining consistent names for default modes

#### Scenario: Sleep mode name is locked

**Given** user is editing Sleep mode
**When** user views the name field
**Then** the field displays "Sleep"
**And** the field is read-only or disabled
**And** user cannot edit the name

#### Scenario: Focus mode name is locked

**Given** user is editing Focus mode
**When** user views the name field
**Then** the field displays "Focus"
**And** the field is read-only or disabled
**And** user cannot edit the name

#### Scenario: Custom mode name is editable

**Given** user is editing a custom mode
**When** user views the name field
**Then** the field is editable
**And** user can enter a custom name

## Technical Notes

- Remove type segmented control (e.g., Pre-Sleep / Focus / Custom selector) and associated helper text
- Add conditional rendering for Sleep-specific explanatory note: `if (mode.type == ModeType.preSleep) { /* show note */ }`
- Reuse `SoundPickerModal` or equivalent from Sleep Timer for external music selection
- Ensure name field is disabled/read-only when `mode.isBuiltIn == true`
- Update audio settings UI to show three radio options or similar selector for None/White Noise/External Music
