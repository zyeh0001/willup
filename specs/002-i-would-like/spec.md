# Feature Specification: Alarms List and Complete Alarm Configuration

**Feature Branch**: `002-i-would-like`
**Created**: 2025-10-11
**Status**: Draft
**Input**: User description: "I would like to finish the create alarm page page and create the alarms page.
1. create a alarms page that will show all the created alarm. each alarm will be show in an alarm card, user will see some preview text of what is the time set, what is the alarm name, what is the scheduled days in week (if its only for a day, show the day name like SUN) if its for several days show a dot on top of the first letter of the day to tag this day is selected (M T W T F S S), also has a radio button for user to turn on/off of the alarm. also will have a circle "+" button for user to go to create alarm page to create new alarms. user can also click the existing alarm to go to edit alarm page. edit alarm is basically same as create alarm page, just change the title and prefill the alarm config for existing alarm.
2. in the create alarm page and edit alarm page, user will be able to select alarm sounds (from default alarm sound in the os). when user click the alarm sound button a modal bottom sheet will appear and list list out default alarm sounds for user to select, another option is for user to use their local music. after user select the alarm, click save button on the bottom to go back to create/edit alarm page, and the selected ring tone name will shown under in the alarm sound card.
3. user can setup snooze option, when user click snooze button, will show a modal bottom sheet with snooze config, user will be able to select snooze time(1 to 5) and duration, user click save to close the modal and go back go create/edit page. with the snooze option setup, when the alarm is rining (in alarm ringing page, will have a snooze button for user to snooze the alarm), if the snooze option is turned off, there will be no snooze button.
4. user can turn on Vibration option, once the vibration option is on, when alarm rings, phone should vibrate (no detail config for vibration, can remove the preview details text in vibration card)
5. when user select alarm time, with days, user the alarm will be created and ring (follow the current alarm ring flow) on the correct day and time
6. for subtle ui change, make the alarm time selection remain the scrolling behavior but only show on the UI of the time previous and next (for example when I am selecting 2:23) on the scroll screen will only show the number of  1 and 3 for the hour and 22 and 24 for the minute. for the preview details on the card tint the text label to be a little grey instead to show it is a description messsage"

## Execution Flow (main)
```
1. Parse user description from Input
   → Key features: alarms list page, alarm creation/editing, sound selection, snooze config, vibration, scheduling
2. Extract key concepts from description
   → Actors: Users creating/managing alarms
   → Actions: View alarms, create alarm, edit alarm, configure sound/snooze/vibration, enable/disable alarm
   → Data: Alarm time, name, scheduled days, sound, snooze settings, vibration toggle, enabled state
   → Constraints: Snooze count 1-5 times, snooze interval in minutes, day-specific scheduling
3. For each unclear aspect:
   → [NEEDS CLARIFICATION: What happens to alarms when edited while enabled?]
   → [NEEDS CLARIFICATION: Maximum number of alarms allowed?]
4. Fill User Scenarios & Testing section
   → User flow identified: view → create/edit → configure → save → enable → trigger
5. Generate Functional Requirements
   → Each requirement testable and numbered
6. Identify Key Entities
   → Alarm entity with time, name, days, sound, snooze, vibration, enabled state
7. Run Review Checklist
   → WARN "Spec has uncertainties marked with [NEEDS CLARIFICATION]"
8. Return: SUCCESS (spec ready for planning after clarifications)
```

---

## ⚡ Quick Guidelines
- ✅ Focus on WHAT users need and WHY
- ❌ Avoid HOW to implement (no tech stack, APIs, code structure)
- 👥 Written for business stakeholders, not developers

---

## Clarifications

### Session 2025-10-11
- Q: What does "snooze time (1 to 5)" and "snooze duration" mean in the snooze configuration? → A: Snooze time = number of snoozes allowed (1-5), duration = minutes between each snooze
- Q: What is the default alarm sound if the user doesn't select one? → A: Device's default alarm/ringtone
- Q: Can users delete alarms from the alarms list? → A: Yes, via PopupMenuButton on top right of alarm card with delete option
- Q: Should the time picker use 12-hour format (with AM/PM) or 24-hour format? → A: Follow device system settings
- Q: How should the create/edit alarm page save the alarm configuration? → A: Explicit "Save" button at bottom of page

---

## User Scenarios & Testing

### Primary User Story
A user wants to create and manage multiple alarms with custom configurations. They open the app to see all their existing alarms, create new alarms with specific times and days, configure alarm sounds (system defaults or local music), set up snooze behavior, enable vibration, and toggle alarms on/off. When an alarm rings at the scheduled time, it follows the configured behavior (sound, vibration, snooze availability).

### Acceptance Scenarios

1. **Given** the user opens the alarms list page, **When** they have no existing alarms, **Then** they see an empty state with a circular "+" button to create a new alarm

2. **Given** the user has created multiple alarms, **When** they view the alarms list page, **Then** each alarm is displayed in a card showing:
   - Alarm time
   - Alarm name
   - Scheduled days (full day name like "SUN" for single day, or M T W T F S S with dots above selected days for multiple days)
   - Toggle switch to enable/disable the alarm
   - PopupMenuButton on top right corner for additional actions

3. **Given** the user is on the alarms list page, **When** they tap the circular "+" button, **Then** they navigate to the create alarm page with empty/default fields

4. **Given** the user is on the alarms list page, **When** they tap an existing alarm card, **Then** they navigate to the edit alarm page with the alarm's current configuration pre-filled

5. **Given** the user is on the create/edit alarm page, **When** they tap the alarm sound configuration option, **Then** a modal bottom sheet appears listing:
   - Default system alarm sounds
   - Option to select local music from their device

6. **Given** the user is viewing the alarm sound selection modal, **When** they select a sound and tap "Save", **Then** the modal closes, they return to the create/edit page, and the selected sound name is displayed under the alarm sound card

7. **Given** the user is on the create/edit alarm page, **When** they tap the snooze configuration option, **Then** a modal bottom sheet appears allowing them to:
   - Select number of snoozes allowed (1 to 5 times)
   - Select duration in minutes between each snooze
   - Save the configuration

8. **Given** the user has configured snooze settings, **When** they tap "Save" in the snooze modal, **Then** the modal closes and they return to the create/edit page with snooze enabled

9. **Given** the user has snooze disabled, **When** the alarm rings, **Then** no snooze button is displayed on the alarm ringing page

10. **Given** the user has snooze enabled, **When** the alarm rings, **Then** a snooze button is displayed on the alarm ringing page

11. **Given** the user is on the create/edit alarm page, **When** they toggle the vibration option on, **Then** vibration is enabled for that alarm (with no additional detail text displayed in the vibration card)

12. **Given** the user has vibration enabled for an alarm, **When** the alarm rings, **Then** the phone vibrates according to system vibration patterns

13. **Given** the user is selecting alarm time, **When** they scroll the time picker, **Then** only the previous and next values are visible (e.g., when selecting 2:23, hours show 1, 2, 3 and minutes show 22, 23, 24)

14. **Given** the user is on the create/edit alarm page, **When** they select a specific time and specific days of the week, **Then** the alarm will trigger at that time on those selected days

15. **Given** the user has saved an alarm with time and days, **When** the scheduled time arrives on a selected day, **Then** the alarm rings following the existing alarm ringing flow

16. **Given** the user is viewing an alarm card on the alarms list page, **When** they tap the PopupMenuButton on the top right corner, **Then** a popup menu appears with a delete option

17. **Given** the user has opened the popup menu on an alarm card, **When** they select the delete option, **Then** the alarm is permanently removed from the list

18. **Given** the user is on the create/edit alarm page and has configured all alarm settings, **When** they tap the "Save" button at the bottom of the page, **Then** the alarm configuration is saved and they are returned to the alarms list page

### Edge Cases

- What happens when the user creates an alarm for a time that has already passed today on a selected day? [NEEDS CLARIFICATION: Does it schedule for next week or skip?]
- What happens if the user edits an enabled alarm while it's scheduled to ring soon?
- What happens if the user selects local music that is later deleted from their device?
- Can the user create duplicate alarms with identical configurations?
- What is the maximum number of alarms a user can create? [NEEDS CLARIFICATION: System limit?]
- What happens when the user selects all 7 days vs no days?
- Can users reorder alarms in the list?

## Requirements

### Functional Requirements

**Alarms List Page**
- **FR-001**: System MUST display all created alarms in a scrollable list view
- **FR-002**: System MUST show each alarm in a card format displaying alarm time, alarm name, scheduled days, and an enable/disable toggle
- **FR-003**: System MUST display day scheduling as full day name (e.g., "SUN") when only one day is selected
- **FR-004**: System MUST display day scheduling as first letters (M T W T F S S) with dots positioned above selected days when multiple days are selected
- **FR-005**: System MUST provide a circular "+" button for creating new alarms
- **FR-006**: System MUST navigate to the create alarm page when the "+" button is tapped
- **FR-007**: System MUST navigate to the edit alarm page when an existing alarm card is tapped
- **FR-008**: System MUST allow users to enable/disable alarms via the toggle switch without entering edit mode
- **FR-009**: System MUST display a PopupMenuButton on the top right corner of each alarm card
- **FR-010**: System MUST show a popup menu with a delete option when the PopupMenuButton is tapped
- **FR-011**: System MUST permanently delete the alarm when the delete option is selected from the popup menu

**Create/Edit Alarm Page**
- **FR-012**: System MUST provide separate titles for "Create Alarm" and "Edit Alarm" contexts
- **FR-013**: System MUST pre-fill alarm configuration fields when editing an existing alarm
- **FR-014**: System MUST provide a time picker with scrolling behavior showing only the previous, current, and next values
- **FR-015**: System MUST display time in the format matching the device's system settings (12-hour with AM/PM or 24-hour format)
- **FR-016**: System MUST allow users to select specific days of the week for alarm scheduling
- **FR-017**: System MUST allow users to set an alarm name
- **FR-018**: System MUST provide an option to configure alarm sound
- **FR-019**: System MUST provide an option to configure snooze settings
- **FR-020**: System MUST provide a vibration toggle option
- **FR-021**: System MUST display preview detail text in a grey tint to indicate it is descriptive information
- **FR-022**: System MUST provide an explicit "Save" button at the bottom of the create/edit alarm page
- **FR-023**: System MUST save the alarm configuration and return to the alarms list when the "Save" button is tapped

**Alarm Sound Selection**
- **FR-024**: System MUST display a modal bottom sheet when the alarm sound option is tapped
- **FR-025**: System MUST list all default operating system alarm sounds in the modal
- **FR-026**: System MUST provide an option to select local music from the user's device
- **FR-027**: System MUST display the selected sound name under the alarm sound card after selection
- **FR-028**: System MUST close the sound selection modal and return to create/edit page when "Save" is tapped
- **FR-029**: System MUST use the device's default alarm/ringtone if no alarm sound is explicitly selected by the user

**Snooze Configuration**
- **FR-030**: System MUST display a modal bottom sheet when the snooze option is tapped
- **FR-031**: System MUST allow users to select the number of snoozes allowed from 1 to 5 times
- **FR-032**: System MUST allow users to select the duration in minutes between each snooze
- **FR-033**: System MUST close the snooze modal and return to create/edit page when "Save" is tapped
- **FR-034**: System MUST display a snooze button on the alarm ringing page when snooze is enabled
- **FR-035**: System MUST NOT display a snooze button on the alarm ringing page when snooze is disabled
- **FR-036**: System MUST limit the number of times an alarm can be snoozed according to the configured snooze count

**Vibration**
- **FR-037**: System MUST allow users to toggle vibration on/off for each alarm
- **FR-038**: System MUST NOT display preview detail text in the vibration configuration card
- **FR-039**: System MUST trigger phone vibration when an alarm rings if vibration is enabled for that alarm

**Alarm Scheduling & Triggering**
- **FR-040**: System MUST create an alarm that will trigger at the selected time on the selected days
- **FR-041**: System MUST trigger alarms following the existing alarm ringing flow (referenced from current implementation)
- **FR-042**: System MUST respect the enabled/disabled state of alarms when scheduling
- **FR-043**: System MUST [NEEDS CLARIFICATION: Handle alarm scheduling when time has passed for current day]
- **FR-044**: System MUST [NEEDS CLARIFICATION: Persist alarms across app restarts]

**User Experience**
- **FR-045**: System MUST display the time picker with only previous, current, and next values visible during scrolling (e.g., when selecting 2:23, show hours 1, 2, 3 and minutes 22, 23, 24)
- **FR-046**: System MUST render preview details and description text in a grey tint to distinguish from primary information
- **FR-047**: System MUST [NEEDS CLARIFICATION: Handle maximum number of alarms if there is a limit]

### Key Entities

- **Alarm**: Represents a scheduled alarm with the following attributes:
  - Time: The hour and minute when the alarm should trigger
  - Name: User-defined label for the alarm
  - Scheduled Days: Array of days of the week (Sunday through Saturday) when the alarm should trigger
  - Alarm Sound: Reference to the selected sound (system default or local music file)
  - Snooze Configuration: Whether snooze is enabled, number of snoozes allowed (1-5), and minutes between each snooze
  - Vibration: Boolean indicating whether phone should vibrate when alarm rings
  - Enabled State: Boolean indicating whether the alarm is active or disabled

---

## Review & Acceptance Checklist

### Content Quality
- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

### Requirement Completeness
- [ ] No [NEEDS CLARIFICATION] markers remain (5 resolved, 4 deferred to planning)
- [x] Requirements are testable and unambiguous (where specified)
- [x] Success criteria are measurable
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

---

## Execution Status

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [ ] Review checklist passed (blocked by clarifications)

---
