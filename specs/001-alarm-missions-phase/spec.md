# Feature Specification: Alarm Missions (Phase 1)

**Feature Branch**: `001-alarm-missions-phase`
**Created**: 2025-10-22
**Status**: Draft
**Input**: User description: "Alarm Missions (Phase 1)

Goal:
Enable users to add and complete "missions" as part of the alarm experience — so the alarm can only be dismissed after completing a task.

⸻

1. Mission Integration
    •    Users should be able to add a mission to each alarm.
    •    For now, only one mission type will be available: "Take a photo in front of a mirror."
    •    The system should be flexible to support additional missions in future releases (e.g., "Repeat a sentence," "Shake phone," etc.).

⸻

2. Missions Page
    •    A new "Choose a Mission" page will list available missions.
    •    Each mission card will include:
    •    Icon and name
    •    Short description
    •    Users can tap a mission card to open a bottom sheet (modal) with more details.

⸻

3. Mission Details (Bottom Sheet)
    •    Bottom sheet content:
    1.    Mission name and description
    2.    Configuration section
    •    Example: for "Take a selfie," user can choose between:
    •    Take a selfie yourself
    •    Take a photo in front of a mirror
    3.    Two buttons:
    •    Try → Runs a demo of the mission for testing.
    •    Confirm → Saves this mission and configuration to the selected alarm.

⸻

4. Alarm Ringing Page Integration
    •    When an alarm rings:
    •    If the alarm has a mission → Show "Start Mission" button.
    •    If the alarm has no mission → Show "Cancel Alarm" button.

⸻

5. Mission Execution Flow
    •    When user clicks Start Mission:
    1.    Alarm sound is paused.
    2.    User is navigated to the Mission page.
    3.    A progress bar appears at the top edge of the screen.
    4.    A 30-second idle timer starts:
    •    If the user does not interact for 30 seconds, they are returned to the ringing page and the alarm resumes.
    5.    Once the mission is successfully completed, the alarm stops completely.

⸻

6. Notes & References
    •    The attached screenshot is an example of a mission selection layout — for inspiration only, not for exact replication.
    •    Focus on building the structure, flow, and logic — the design can follow later according to our theme."

## Execution Flow (main)
```
1. Parse user description from Input
   → If empty: ERROR "No feature description provided"
2. Extract key concepts from description
   → Identify: actors, actions, data, constraints
3. For each unclear aspect:
   → Mark with [NEEDS CLARIFICATION: specific question]
4. Fill User Scenarios & Testing section
   → If no clear user flow: ERROR "Cannot determine user scenarios"
5. Generate Functional Requirements
   → Each requirement must be testable
   → Mark ambiguous requirements
6. Identify Key Entities (if data involved)
7. Run Review Checklist
   → If any [NEEDS CLARIFICATION]: WARN "Spec has uncertainties"
   → If implementation details found: ERROR "Remove tech details"
8. Return: SUCCESS (spec ready for planning)
```

---

## Clarifications

### Session 2025-10-22
- Q: What specific user interactions should reset the 30-second idle timer during mission execution? → A: Mission-specific interactions reset the timer. For photo missions: camera actions (capture, preview, retake buttons). For voice missions: record/replay buttons. General principle: any action related to the mission itself resets the timer.
- Q: What should happen if the device runs out of storage space during photo capture in a mission? → A: Accept the capture attempt as mission success (alarm dismisses) but show a warning message notifying user that storage is full and no photo was saved.
- Q: Should alarms override Do Not Disturb (DND) mode when they trigger, and should mission requirements still apply? → A: Provide user setting to choose DND behavior per alarm (user-configurable override). Default behavior is to override DND.

---

## ⚡ Quick Guidelines
- ✅ Focus on WHAT users need and WHY
- ❌ Avoid HOW to implement (no tech stack, APIs, code structure)
- 👥 Written for business stakeholders, not developers

### Section Requirements
- **Mandatory sections**: Must be completed for every feature
- **Optional sections**: Include only when relevant to the feature
- When a section doesn't apply, remove it entirely (don't leave as "N/A")

### For AI Generation
When creating this spec from a user prompt:
1. **Mark all ambiguities**: Use [NEEDS CLARIFICATION: specific question] for any assumption you'd need to make
2. **Don't guess**: If the prompt doesn't specify something (e.g., "login system" without auth method), mark it
3. **Think like a tester**: Every vague requirement should fail the "testable and unambiguous" checklist item
4. **Common underspecified areas**:
   - User types and permissions
   - Data retention/deletion policies
   - Performance targets and scale
   - Error handling behaviors
   - Integration requirements
   - Security/compliance needs

---

## User Scenarios & Testing

### Primary User Story
A user sets an alarm with a mission requirement to ensure they wake up properly. When the alarm rings, they must complete the assigned mission (taking a mirror photo) before they can dismiss the alarm. This prevents the user from quickly dismissing the alarm while half-asleep and encourages them to physically get up and complete a task, ensuring they are fully awake.

### Acceptance Scenarios

#### Scenario 1: Setting a mission for an alarm
1. **Given** the user is on the Create/Edit Alarm page
2. **When** the user taps the section to add a mission
3. **Then** the app navigates to the Mission Selection page showing available mission cards with icons, names, and short descriptions
4. **When** the user taps the "Take a photo in front of a mirror" mission card
5. **Then** a bottom sheet modal appears displaying:
   - Mission name and full description
   - Configuration options (e.g., "Take a selfie yourself" vs "Take a photo in front of a mirror")
   - "Try" button for testing the mission
   - "Confirm" button for saving the selection
6. **When** the user selects a configuration option and taps "Confirm"
7. **Then** the mission is saved to the alarm and the user returns to the Create/Edit Alarm page with the mission displayed

#### Scenario 2: Testing a mission before confirming
1. **Given** the user has opened the mission details bottom sheet
2. **When** the user taps the "Try" button
3. **Then** the system requests camera permission (if not already granted)
4. **When** camera permission is granted
5. **Then** the mission execution interface launches for demonstration
6. **When** the user completes the mission demonstration
7. **Then** the user returns to the mission details bottom sheet
8. **And** the "Confirm" button remains available to save the mission to the alarm

#### Scenario 2b: Permission denied during mission selection
1. **Given** the user has opened the mission details bottom sheet for a photo mission
2. **When** the user taps "Try" or "Confirm" button
3. **Then** the system requests camera permission
4. **When** the user denies camera permission
5. **Then** the system routes the user back to the Missions Selection page
6. **And** the user can select a different mission that may require different permissions

#### Scenario 3: Alarm rings with mission assigned
1. **Given** an alarm has a mission configured and the alarm time arrives
2. **When** the alarm triggers
3. **Then** the app displays the Alarm Ringing page with a "Start Mission" button (instead of "Cancel Alarm")
4. **And** the alarm sound plays

#### Scenario 4: Completing a mission successfully
1. **Given** the alarm is ringing with a mission assigned
2. **When** the user taps "Start Mission"
3. **Then** the alarm sound pauses immediately
4. **And** the app navigates to the Mission Execution page
5. **And** a progress bar appears at the top edge of the screen
6. **And** a 30-second idle timer begins
7. **When** the user interacts with the mission (e.g., opens camera, attempts photo)
8. **Then** the idle timer resets
9. **When** the user successfully completes the mission (takes and submits a photo)
10. **Then** the alarm stops completely and does not resume
11. **And** the app navigates to the Success page
12. **When** the user exits from the Success page
13. **Then** the user returns to normal app state

#### Scenario 5: Idle timeout during mission
1. **Given** the user has started a mission and the alarm sound is paused
2. **When** 30 seconds pass with no user interaction
3. **Then** the app navigates back to the Alarm Ringing page
4. **And** the alarm sound resumes
5. **And** the "Start Mission" button is available again for retry

#### Scenario 6: Force-close during mission execution
1. **Given** the user has started a mission and the alarm sound is paused
2. **When** the user force-closes the app
3. **Then** the 30-second idle countdown continues running in the background
4. **When** the countdown expires
5. **And** the app is relaunched or brought back by the system
6. **Then** the Alarm Ringing screen appears automatically
7. **And** the alarm sound resumes

#### Scenario 7: Alarm rings without mission assigned
1. **Given** an alarm has no mission configured and the alarm time arrives
2. **When** the alarm triggers
3. **Then** the app displays the Alarm Ringing page with a "Cancel Alarm" button (instead of "Start Mission")
4. **When** the user taps "Cancel Alarm"
5. **Then** the alarm stops immediately without requiring any mission completion

### Edge Cases
- **What happens if the user force-closes the app during mission execution?** The 30-second idle countdown continues running even when app is force-closed. When the countdown expires, the Alarm Ringing screen will show automatically when the app is relaunched or brought back by the system.
- **What happens if the user backgrounds the app during mission execution?** The 30-second idle timer should continue running. If timer expires while app is backgrounded, alarm should resume and return to ringing page when app is brought to foreground.
- **What happens if the user denies camera permissions when trying a photo mission?** User is routed back to the Missions Selection page to select a different mission (as different missions may require different permissions).
- **Can a user remove a mission from an alarm after adding it?** Yes, on the Create/Edit Alarm page, users can add and delete missions linked to the alarm.
- **What happens if the user's device runs out of storage during photo capture?** The mission is accepted as successfully completed (alarm dismisses), but a warning message is displayed to notify the user that storage is full and no photo was saved.
- **Can multiple alarms have the same mission assigned?** Yes, missions are reusable across alarms.
- **What defines "successful completion" for the mirror photo mission in Phase 1?** In this PR, any photo taken and submitted counts as success. Photo validation (AI-based mirror detection) will be implemented in a future PR.
- **What happens if device is in Do Not Disturb mode when alarm triggers?** Users can configure DND override behavior per alarm via a setting (default: enabled). When DND override is enabled, alarm sounds and missions apply as normal. When disabled, alarm respects DND settings.

---

## Requirements

### Functional Requirements

#### Mission Selection & Configuration
- **FR-001**: System MUST provide a Mission Selection page accessible from the Create/Edit Alarm flow
- **FR-002**: Mission Selection page MUST display mission cards in a grid or list layout with icon, name, and short description for each mission type
- **FR-003**: System MUST include exactly one mission type for Phase 1: "Take a photo in front of a mirror"
- **FR-004**: System MUST support adding additional mission types in future releases without breaking existing functionality (extensible mission architecture)
- **FR-005**: System MUST allow users to tap a mission card to open a bottom sheet modal with detailed information
- **FR-006**: Mission details bottom sheet MUST display: mission name, full description, configuration options specific to the mission type, "Try" button, and "Confirm" button
- **FR-007**: System MUST allow users to select configuration options within the mission details (e.g., selfie vs mirror photo for photo missions)
- **FR-008**: "Try" button MUST launch a demonstration of the mission execution interface for testing purposes
- **FR-009**: "Confirm" button MUST save the selected mission and its configuration to the alarm being edited/created
- **FR-010**: System MUST return user to Create/Edit Alarm page after mission is confirmed

#### Alarm Integration
- **FR-011**: Alarm model MUST support storing an optional mission assignment (zero or one mission per alarm)
- **FR-012**: Create/Edit Alarm page MUST display a section showing the currently assigned mission (if any) or option to add a mission
- **FR-013**: Create/Edit Alarm page MUST allow users to add and delete missions linked to the alarm
- **FR-014**: System MUST allow users to edit alarm configurations independently of mission assignments
- **FR-015**: Alarm model MUST support a user-configurable Do Not Disturb (DND) override setting per alarm (default: enabled)
- **FR-016**: When DND override is enabled for an alarm, the alarm MUST sound and mission requirements MUST apply regardless of device DND status
- **FR-017**: When DND override is disabled for an alarm, the alarm MUST respect device DND settings

#### Alarm Ringing Behavior
- **FR-018**: When an alarm with a mission assignment triggers, Alarm Ringing page MUST display a "Start Mission" button
- **FR-019**: When an alarm without a mission assignment triggers, Alarm Ringing page MUST display a "Cancel Alarm" button
- **FR-020**: "Cancel Alarm" button MUST immediately stop the alarm sound and dismiss the ringing interface
- **FR-021**: Alarm sound MUST continue playing until either mission is completed or "Cancel Alarm" is tapped (for no-mission alarms)
- **FR-022**: If app is force-closed during mission execution, the 30-second idle countdown MUST continue running in the background
- **FR-023**: When idle countdown expires after force-close, system MUST automatically show the Alarm Ringing screen when app is relaunched or brought back by the system

#### Mission Execution Flow
- **FR-024**: When user taps "Start Mission" button, alarm sound MUST pause immediately
- **FR-025**: System MUST navigate user to the Mission Execution page specific to the assigned mission type
- **FR-026**: Mission Execution page MUST display a progress bar at the top edge of the screen
- **FR-027**: System MUST start a 30-second idle timer when mission execution begins
- **FR-028**: Idle timer MUST reset whenever user performs mission-specific interactions (e.g., for photo missions: camera capture, preview, or retake actions; for voice missions: record or replay buttons)
- **FR-029**: If idle timer reaches 30 seconds without user interaction, system MUST automatically navigate back to Alarm Ringing page
- **FR-030**: If idle timer expires, alarm sound MUST resume playing
- **FR-031**: User MUST be able to retry mission by tapping "Start Mission" again after idle timeout
- **FR-032**: When mission is successfully completed, alarm sound MUST stop completely
- **FR-033**: System MUST navigate user to a Success page after mission completion
- **FR-034**: Success page MUST allow user to exit and return to normal app state

#### Mission Execution - Photo Mission
- **FR-035**: System MUST request camera permission when user taps "Try" or "Confirm" button on the Mission Selection page
- **FR-036**: If camera permission is denied, system MUST route user back to the Missions Selection page to choose a different mission
- **FR-037**: Photo mission MUST activate device camera when mission execution begins
- **FR-038**: Photo mission MUST capture a photo when user takes the picture
- **FR-039**: For Phase 1, any photo taken and submitted MUST count as successful mission completion (no validation required)
- **FR-040**: Photo validation (AI-based mirror detection) will be implemented in a future PR and is out of scope for Phase 1
- **FR-041**: User MUST be able to retake photo before submission
- **FR-042**: If photo capture fails due to insufficient storage space, system MUST accept the attempt as mission success (alarm dismisses) and display a warning message notifying user that storage is full and no photo was saved

### Key Entities

- **Mission**: Represents a task type that can be assigned to alarms
  - Has a unique identifier, name, description, icon
  - Contains configuration options (e.g., photo type: selfie vs mirror)
  - Defines validation logic for completion
  - Defines which user interactions are considered mission-specific for idle timer reset purposes
  - Extensible to support future mission types (shake, voice, etc.)

- **MissionConfiguration**: Represents user-selected settings for a specific mission instance
  - References a Mission type
  - Stores selected configuration option values (e.g., "mirror photo" selected for photo mission)
  - Persists with alarm data

- **Alarm** (extended): Existing alarm entity now includes mission relationship
  - Has optional one-to-one relationship with MissionConfiguration
  - Retains existing properties: time, name, days, sound, vibration, snooze, etc.
  - Mission assignment is optional (alarms can exist without missions)
  - Includes DND override setting (boolean, default: true) to control whether alarm overrides device Do Not Disturb mode

- **MissionProgress**: Represents real-time state during mission execution
  - Tracks idle timer countdown (30 seconds)
  - Records user interactions to reset timer
  - Stores validation attempts and results
  - Determines when to timeout or complete
  - Persists countdown state to handle app force-close scenarios

- **SuccessPage**: Represents the completion screen shown after mission success
  - Displays success feedback to user
  - Provides exit option to return to normal app state
  - Confirms alarm has been dismissed

---

## Review & Acceptance Checklist
*GATE: Automated checks run during main() execution*

### Content Quality
- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

### Requirement Completeness
- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

**✅ ALL CLARIFICATIONS RESOLVED (10 total):**
1. ✅ App force-close during mission: idle countdown continues, alarm resumes after timeout
2. ✅ Camera permission denial: user routed back to mission selection page
3. ✅ Mission removal/change: users can add/delete missions from Create/Edit Alarm page
4. ✅ Mirror photo validation: Phase 1 accepts any photo submission (validation in future PR)
5. ✅ Camera permission timing: requested when user taps "Try" or "Confirm"
6. ✅ Photo validation feedback: not needed in Phase 1 (any photo succeeds)
7. ✅ Success page: added as navigation target after mission completion
8. ✅ **Idle timer interactions**: Mission-specific actions reset timer (camera buttons for photo, record/replay for voice)
9. ✅ **Storage full handling**: Accept as success, show warning that no photo saved
10. ✅ **DND behavior**: User-configurable per alarm (default: override enabled)

---

## Execution Status
*Updated by main() during processing*

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [x] Review checklist passed (with warnings)

---

## Next Steps

The specification is now complete with all ambiguities resolved (10/10 clarifications addressed).

1. **Ready for Planning**: Run `/plan` to create technical design and implementation plan
2. **Implementation Phase**: Execute tasks generated from planning artifacts

### Phase 1 Scope Summary
- Mission selection UI with single photo mission type
- Camera permission handling with fallback to mission selection
- Mission execution with 30-second idle timeout
- Force-close resilience with background countdown
- Success page after mission completion
- **Deferred to future PR**: AI-based photo validation (mirror detection)
