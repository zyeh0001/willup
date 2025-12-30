# modes-creation-flow Specification

## Purpose
TBD - created by archiving change enhance-modes-ui-audio. Update Purpose after archive.
## Requirements
### Requirement: Direct Navigation to Mode Settings

When user initiates mode creation, the app SHALL navigate directly to the Mode Settings page without intermediate selection screens.

**Priority:** P0
**Rationale:** Reduces friction in mode creation workflow; type selection was an unnecessary step since Custom modes support full configuration

#### Scenario: User taps add button on Modes List page

**Given** user is viewing the Modes List page
**When** user taps the "+" (add) button
**Then** app navigates directly to Mode Settings page in create state
**And** no type selection bottom sheet is displayed

### Requirement: Custom Type Default for New Modes

All newly created modes SHALL have type `ModeType.custom` by default.

**Priority:** P0
**Rationale:** Custom type supports all configuration options; eliminates need for upfront type selection

#### Scenario: New mode is created

**Given** user is creating a new mode
**When** the Mode Settings page loads
**Then** the mode's type field is set to `ModeType.custom`
**And** no UI element displays or allows changing the type

### Requirement: Mode Name Defaults

New custom modes SHALL have a placeholder name that prompts user input.

**Priority:** P1
**Rationale:** Clear UX signal that custom modes require user-defined names

#### Scenario: New custom mode displays name field

**Given** user is creating a new mode (type: Custom)
**When** the Mode Settings page loads
**Then** the name field shows placeholder text (e.g., "My Mode" or empty)
**And** the name field is editable

#### Scenario: Built-in mode names remain locked

**Given** user is editing a built-in mode (Sleep or Focus)
**When** the Mode Settings page loads
**Then** the name field shows the default name ("Sleep" or "Focus")
**And** the name field is read-only or disabled

