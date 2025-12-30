# Capability: modes-ui-consistency

**Scope:** Modes UI Consistency
**Type:** New Capability
**Related Capabilities:** None

## Overview

Ensures visual and interaction consistency between the Modes feature and the Alarms feature by unifying the three-dot overflow menu design and aligning the Discard Changes modal with the Start Mode confirmation modal.

## ADDED Requirements

### Requirement: Unified Overflow Menu Component

The three-dot overflow menu on Modes cards SHALL use the same component, styling, and behavior as the Alarms page overflow menu.

**Priority:** P0
**Rationale:** Consistent UI patterns improve usability and reduce cognitive load

#### Scenario: Overflow menu visual style matches Alarms

**Given** user views the Modes List page with mode cards
**When** user observes the three-dot menu icon
**Then** the icon, spacing, and background color match the Alarms page three-dot menu
**And** the menu uses the same `PopupMenuButton` or shared component

#### Scenario: Overflow menu interaction matches Alarms

**Given** user taps the three-dot menu on a mode card
**When** the dropdown menu appears
**Then** the animation, timing, and visual effects match the Alarms page menu
**And** the menu items use identical typography and spacing

#### Scenario: Overflow menu options remain functional

**Given** the overflow menu has been unified with Alarms design
**When** user selects "Edit" or "Delete" from the menu
**Then** the existing functionality (navigation to edit, delete confirmation) works as before
**And** no functional regressions occur

### Requirement: Discard Changes Modal Consistency

The Discard Changes confirmation modal SHALL match the Start Mode confirmation modal design system.

**Priority:** P1
**Rationale:** Consistent modal patterns across the app improve UX and maintain design system integrity

#### Scenario: Discard Changes modal matches Start Mode modal layout

**Given** user edits a mode and attempts to leave without saving
**When** the Discard Changes modal appears
**Then** the modal layout matches the Start Mode confirmation modal
**And** the same container dimensions, corner radius, and padding are used

#### Scenario: Discard Changes modal typography matches Start Mode modal

**Given** the Discard Changes modal is displayed
**When** user reads the modal content
**Then** the title and body text use the same font sizes and weights as Start Mode modal
**And** line height and letter spacing match

#### Scenario: Discard Changes modal button styling

**Given** the Discard Changes modal is displayed
**When** user views the action buttons
**Then** the "Discard" button uses red (destructive) styling
**And** the "Cancel" button uses secondary (text or non-filled) styling
**And** button alignment and spacing match the Start Mode modal

## Technical Notes

- Extract Alarms overflow menu into a shared component (e.g., `OverflowMenuButton` in `lib/shared/widgets/`)
- Import and reuse the shared component in Modes List page
- Update `DiscardChangesModal` to use the same design tokens as `StartModeConfirmationDialog`
- Ensure consistent use of theme values (no hardcoded colors/spacing)
- Add widget tests to verify visual consistency between components
