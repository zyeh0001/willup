# Feature Specification: Alarm Time Picker and Permission Setup Fixes

**Feature Branch**: `004-alarm-small-fixes`
**Created**: 2025-10-20
**Status**: Draft
**Input**: User description: "alarm small fixes: several small fixes for alarm feature, when user first create an alarm, the time is set to 8:00 in am, however with this setup, the time and hour scroll isn't infinate scroll, user can only scroll on one direction. the time picker works correctly when user edit the alarm. 2. can you go through the permision that user need to give for the alarm function to run correctly? I want to have another permission page before user go into alarms page (will detect if user gives the permission required, if not, show the page and guide user to give permission), you can follow the permission steps that already created for modes page here'/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/modes/presentation/app_blocker/permission_steps.dart' to build the permission setup for alarm."

## Clarifications

### Session 2025-10-20
- Q: What permissions must ALL users grant regardless of alarm configuration? → A: All alarm-related permissions upfront including camera and microphone (even if missions not selected yet)
- Q: Can users dismiss or skip the permission setup page without granting all permissions? → A: Yes, users can skip entirely (permissions requested later when they try to create an alarm)
- Q: When a user denies a required permission, what should happen? → A: Repeatedly prompt until granted or user exits the flow
- Q: When a user navigates to system settings but returns without granting a permission, what should happen? → A: Return to permission setup page showing incomplete status for that permission
- Q: When a user revokes a previously granted alarm permission and then tries to access the alarms feature, what should happen? → A: Show permission setup page again as if first time (require re-granting before accessing alarms list)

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

## User Scenarios & Testing *(mandatory)*

### Primary User Story

**Issue 1: Time Picker Infinite Scroll**
When a user creates a new alarm, they need to select a time using hour and minute pickers. Currently, when creating a new alarm with the default time of 8:00 AM, the time picker scrolls are limited to one direction only, preventing users from scrolling backward to select earlier times or forward infinitely. This issue does not occur when editing an existing alarm.

**Issue 2: Alarm Permission Setup**
Before users can access the main alarms feature, they need to grant certain system permissions for alarms to function correctly (notification permissions, wake lock, etc.). Currently, there is no permission setup flow to guide users through granting these required permissions before they reach the alarms page.

### Acceptance Scenarios

**Time Picker Fix:**
1. **Given** a user is creating a new alarm for the first time, **When** they interact with the hour picker from the default 8:00 AM time, **Then** they can scroll infinitely in both directions (forward to 9, 10, 11... and backward to 7, 6, 5...)
2. **Given** a user is creating a new alarm for the first time, **When** they interact with the minute picker from the default 8:00 AM time, **Then** they can scroll infinitely in both directions
3. **Given** a user is editing an existing alarm, **When** they interact with the time picker, **Then** the infinite scroll continues to work correctly (no regression)

**Permission Setup Flow:**
4. **Given** a user opens the app and navigates to the alarms feature, **When** required alarm permissions have not been granted, **Then** they are shown a permission setup page before accessing the alarms list
5. **Given** a user is on the permission setup page, **When** they view the permission requirements, **Then** they see clear steps explaining what permissions are needed and why
6. **Given** a user has granted all required alarm permissions, **When** they navigate to the alarms feature, **Then** they bypass the permission page and go directly to the alarms list
7. **Given** a user is on the permission setup page, **When** they grant each required permission, **Then** the system detects the granted permission and updates the UI to reflect completion
8. **Given** a user is on the permission setup page, **When** they skip or dismiss the page without granting all permissions, **Then** they can still access the alarms list
9. **Given** a user skipped permission setup and tries to create a new alarm, **When** they initiate alarm creation, **Then** the system prompts them to grant the required permissions before proceeding with alarm creation
10. **Given** a user is prompted for a required permission during alarm creation, **When** they deny the permission, **Then** the system continues to prompt for that permission until granted or the user exits the alarm creation flow
11. **Given** a user is on the permission setup page and navigates to system settings for a permission, **When** they return to the app without granting the permission, **Then** they are returned to the permission setup page showing incomplete status for that permission
12. **Given** a user previously granted all alarm permissions and later revokes one or more permissions, **When** they navigate to the alarms feature, **Then** they are shown the permission setup page again requiring re-granting before accessing the alarms list

### Edge Cases

**Time Picker:**
- What happens when a user scrolls rapidly in either direction on the time picker during alarm creation?
- How does the system handle switching between AM and PM while scrolling the hour picker?

**Permission Setup:**
- When should the system stop prompting for permissions if user continues to deny?

## Requirements *(mandatory)*

### Functional Requirements

**Time Picker Fixes:**
- **FR-001**: System MUST allow infinite bidirectional scrolling on the hour picker when creating a new alarm from the default 8:00 AM time
- **FR-002**: System MUST allow infinite bidirectional scrolling on the minute picker when creating a new alarm from the default 8:00 AM time
- **FR-003**: System MUST maintain existing infinite scroll behavior when editing alarms (no regression)
- **FR-004**: Time picker MUST display the same scrolling behavior for alarm creation as it does for alarm editing

**Permission Setup:**
- **FR-005**: System MUST detect whether required alarm permissions have been granted before allowing access to the alarms feature
- **FR-006**: System MUST display a permission setup page when required alarm permissions are missing
- **FR-007**: Permission setup page MUST show step-by-step guidance for each required permission
- **FR-008**: Each permission step MUST include a title and description explaining why the permission is needed
- **FR-009**: System MUST provide a way for users to navigate to system settings to grant each permission
- **FR-010**: System MUST detect when permissions are granted and update the permission setup page UI accordingly
- **FR-011**: System MUST allow users to skip or dismiss the permission setup page and access the alarms list without granting permissions
- **FR-012**: System MUST prompt users for required permissions when they attempt to create an alarm if permissions were not granted during initial setup
- **FR-013**: System MUST repeatedly prompt for a required permission when denied until the permission is granted or the user exits the alarm creation flow
- **FR-014**: System MUST allow users to exit the alarm creation flow at any time to abandon the permission request process
- **FR-015**: System MUST return users to the permission setup page when they navigate back from system settings without granting a permission
- **FR-016**: Permission setup page MUST display incomplete status for permissions that have not been granted
- **FR-017**: System MUST re-check permissions each time users navigate to the alarms feature to detect revoked permissions
- **FR-018**: System MUST show the permission setup page when any previously granted permission has been revoked, blocking access to the alarms list until permissions are re-granted
- **FR-019**: Permission setup flow MUST follow the same pattern as the existing modes feature permission setup

**Required Permissions for Alarms:**
- **FR-020**: System MUST require notification permission for alarm scheduling and triggering
- **FR-021**: System MUST require exact schedule alarms permission for precise alarm timing
- **FR-022**: System MUST require wake lock permission to keep device awake during alarm
- **FR-023**: System MUST require full screen intent permission to display alarm over lock screen
- **FR-024**: System MUST require vibration permission for alarm haptic feedback
- **FR-025**: System MUST require system alert window permission to overlay alarm screen
- **FR-026**: System MUST require camera permission for mirror selfie mission functionality
- **FR-027**: System MUST require microphone permission for voice affirmation mission functionality
- **FR-028**: All alarm permissions are mandatory and MUST be granted before users can create or edit alarms

### Key Entities

- **Permission Step**: Represents a single permission requirement with a unique key identifier, display title, and description explaining the purpose (all alarm permissions are required, none are optional)
- **Permission Status**: Represents the current state of permission grants for the alarm feature, tracking which permissions have been granted and which are pending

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

---

## Execution Status
*Updated by main() during processing*

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [x] Review checklist passed

---

## Notes for Planning Phase

**Clarifications Resolved:**
1. ✅ All alarm permissions must be requested upfront: notifications, exact alarms, wake lock, full screen intent, vibration, system alert window, camera, and microphone (even if missions not yet selected)
2. ✅ Permission setup page is dismissible - users can skip and access alarms list, but will be prompted for permissions when attempting to create an alarm
3. ✅ When a user denies a required permission, the system will repeatedly prompt until the permission is granted or the user exits the alarm creation flow
4. ✅ When a user navigates to system settings but returns without granting a permission, they are returned to the permission setup page showing incomplete status for that permission
5. ✅ When a user revokes a previously granted permission, the permission setup page is shown again and blocks access to the alarms list until permissions are re-granted

**Dependencies:**
- Existing modes feature permission setup pattern (reference implementation at `/Users/charles.yeh/Documents/Charles/Apps/willup/lib/features/modes/presentation/app_blocker/permission_steps.dart`)
- Current alarm creation and editing flows
- Current time picker component used in alarm feature

**Success Metrics:**
- Users can scroll time picker in both directions when creating new alarms
- Users successfully grant all required permissions before accessing alarms
- Zero user confusion about why permissions are needed (measured by support requests or user feedback)
