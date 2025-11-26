# Spec: shape-mission-configuration

## MODIFIED Requirements

### Requirement: Shape mission configuration modal displays action buttons

The shape mission configuration modal MUST display "Try Now" and "Confirm" action buttons at the bottom of the modal, consistent with other mission types (Selfie and Shake).

Action buttons are essential for users to test and save their mission configuration. Without these buttons, the shape mission is unusable.

#### Scenario: User opens shape mission from missions page in selection mode

**Given**:
- User is on Create Alarm screen
- User taps "Add Mission" button
- User is navigated to Missions Selection page (`selectionMode=true`)

**When**:
- User taps the "Perfect Shape" mission card

**Then**:
- A bottom sheet modal appears
- Modal title is "Draw a Perfect Shape"
- Modal displays shape configuration options (shape type selector, passing score selector)
- Modal displays a "Try Now" button (outlined, left side)
- Modal displays a "Confirm" button (filled, right side)

---

### Requirement: Try Now button navigates to preview mode

When the user taps "Try Now" in the shape mission configuration modal, the app MUST close the modal and navigate to the mission preview screen with the current configuration.

Users need to test their shape mission configuration before committing it to an alarm.

#### Scenario: User taps Try Now in shape mission modal

**Given**:
- User has opened the Perfect Shape mission modal
- User has selected shape types (e.g., Circle + Triangle)
- User has selected passing score (e.g., 80%)

**When**:
- User taps the "Try Now" button

**Then**:
- Modal closes
- App navigates to `/missions/preview` route
- Preview screen receives `MissionRequirement.shape()` with:
  - `eligibleShapes`: user's selected shapes
  - `passingScore`: user's selected score (e.g., 0.8)
- Preview screen displays shape execution interface
- User can test drawing shapes with selected configuration

---

### Requirement: Confirm button saves configuration

When the user taps "Confirm" in the shape mission configuration modal (in selection mode), the app MUST close the modal and return the configured mission data to the calling screen.

Users need to save their shape mission configuration to add it to their alarm.

#### Scenario: User taps Confirm in shape mission modal

**Given**:
- User has opened the Perfect Shape mission modal in selection mode
- User has selected shape types (e.g., Random - all shapes)
- User has selected passing score (e.g., 70%)

**When**:
- User taps the "Confirm" button

**Then**:
- Modal closes
- Function returns `Map<String, dynamic>` containing:
  - `missionRequirement`: `MissionRequirement.shape(eligibleShapes: [...], passingScore: 0.7)`
  - `displayData`: includes type, color, icon, name, configSummary
- Calling screen (Missions Selection page) pops with this data
- Create Alarm screen receives the data and displays the shape mission

---

### Requirement: Button visibility matches other missions

The shape mission configuration modal MUST display buttons with the same behavior as selfie and shake missions - "Try Now" always visible, "Confirm" visible only when `showSaveButton=true`.

Consistent UX across all mission types.

#### Scenario: Shape mission modal in non-selection mode

**Given**:
- User is on Missions page (not selection mode, `selectionMode=false`)
- User taps "Perfect Shape" mission card

**When**:
- Modal opens

**Then**:
- Modal displays "Try Now" button
- Modal does NOT display "Confirm" button (because `showSaveButton=false`)

#### Scenario: Shape mission modal in selection mode

**Given**:
- User is on Create Alarm screen
- User taps "Add Mission"
- User is in selection mode (`selectionMode=true`)
- User taps "Perfect Shape" mission card

**When**:
- Modal opens

**Then**:
- Modal displays "Try Now" button
- Modal displays "Confirm" button (because `showSaveButton=true`)
