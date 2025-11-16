# missions Specification

## Purpose
TBD - created by archiving change add-selfie-mission-execution. Update Purpose after archive.
## Requirements
### Requirement: Selfie Mission Execution
The system SHALL provide a selfie mission execution screen that allows users to take photos using the device camera to complete alarm dismissal missions.

#### Scenario: User starts selfie mission from alarm
- **WHEN** alarm is ringing and user taps "Start Mission" with a selfie mission configured
- **THEN** the system navigates to selfie execution screen with camera preview active

#### Scenario: Successful selfie capture
- **WHEN** user captures a selfie photo
- **THEN** the system validates the photo (stubbed validation) and navigates to success screen if valid

#### Scenario: Failed selfie validation
- **WHEN** selfie validation fails (stubbed random failure)
- **THEN** the system shows error message and allows user to retry

#### Scenario: Idle timeout during mission
- **WHEN** user is inactive for 30 seconds during selfie mission
- **THEN** the system pauses mission, resumes alarm ringing, and returns to alarm screen

### Requirement: Camera Service Integration
The system SHALL provide camera service to access device camera and capture photos for mission validation.

#### Scenario: Camera permission granted - selfie mode
- **WHEN** selfie mission starts with `requireMirror: false` and camera permission is granted
- **THEN** the system initializes front camera and displays preview

#### Scenario: Camera permission granted - mirror mode
- **WHEN** selfie mission starts with `requireMirror: true` and camera permission is granted
- **THEN** the system initializes rear camera and displays preview

#### Scenario: Camera permission denied
- **WHEN** selfie mission starts and camera permission is denied
- **THEN** the system shows permission error and prompts user to grant access

### Requirement: On-Device Face Detection Validation
The system SHALL provide on-device face detection validation using `google_mlkit_face_detection` without requiring API keys or cloud connectivity.

#### Scenario: Selfie validation - successful
- **WHEN** photo is captured with `requireMirror: false`
- **THEN** the system validates exactly 1 face detected, front-facing (Euler Y < 15°), smiling (probability > 0.7), and brightness > 0.6, returning success

#### Scenario: Selfie validation - not smiling
- **WHEN** photo is captured with `requireMirror: false` but user is not smiling (probability ≤ 0.7)
- **THEN** the system returns failure with message "Please smile for the camera"

#### Scenario: Selfie validation - not front-facing
- **WHEN** photo is captured with `requireMirror: false` but face angle is wrong (Euler Y ≥ 15°)
- **THEN** the system returns failure with message "Please face the camera directly"

#### Scenario: Mirror selfie validation - successful
- **WHEN** photo is captured with `requireMirror: true`
- **THEN** the system validates exactly 1 face detected, slightly sideways (Euler Y 10°–45°), centered horizontally (within 25% of width), and brightness > 0.6, returning success

#### Scenario: Mirror selfie validation - not sideways
- **WHEN** photo is captured with `requireMirror: true` but face is too frontal (Euler Y < 10°) or too sideways (Euler Y > 45°)
- **THEN** the system returns failure with message "Please angle yourself towards the mirror"

#### Scenario: Mirror selfie validation - not centered
- **WHEN** photo is captured with `requireMirror: true` but face is not horizontally centered (outside 25% of width)
- **THEN** the system returns failure with message "Please center yourself in the frame"

#### Scenario: Brightness validation failure
- **WHEN** photo is captured but brightness < 0.6 (calculated from average pixel value)
- **THEN** the system returns failure with message "Please turn on the light or move to a brighter area"

#### Scenario: No face detected
- **WHEN** photo is captured but no faces detected
- **THEN** the system returns failure with message "No face detected. Please try again"

#### Scenario: Multiple faces detected
- **WHEN** photo is captured but more than 1 face detected
- **THEN** the system returns failure with message "Multiple faces detected. Please ensure only you are in the frame"

### Requirement: Brightness Analysis
The system SHALL analyze photo brightness using the `image` package to calculate average pixel values.

#### Scenario: Brightness calculation
- **WHEN** photo is captured
- **THEN** the system decodes image, calculates average pixel value across all pixels, and determines if brightness > 0.6 (normalized to 0-1 scale)

### Requirement: Mission Configuration Persistence
The system SHALL save selfie mission configuration from missions UI to alarm model using `MissionRequirement.selfie`.

#### Scenario: User selects mirror selfie option
- **WHEN** user selects "mirror" option and saves in mission configuration modal
- **THEN** the system creates `MissionRequirement.selfie(requireMirror: true)` and returns it to create/edit alarm screen

#### Scenario: User selects smile selfie option
- **WHEN** user selects "smile" option and saves in mission configuration modal
- **THEN** the system creates `MissionRequirement.selfie(requireMirror: false)` and returns it to create/edit alarm screen

#### Scenario: Saving alarm with mission
- **WHEN** user saves alarm from create/edit screen with selected missions
- **THEN** the system adds all `MissionRequirement` objects to alarm's `missions` field and persists to storage

### Requirement: Alarm-to-Mission Execution Flow
The system SHALL navigate from alarm ringing screen to mission execution with correct configuration.

#### Scenario: Start mission from alarm
- **WHEN** alarm is ringing and user taps "Start Mission" button
- **THEN** the system retrieves alarm's first mission, extracts `requireMirror` parameter, and navigates to `/missions/execute?requireMirror=true/false&alarmId=<id>`

#### Scenario: Mission success dismisses alarm
- **WHEN** mission execution succeeds
- **THEN** the system navigates to success screen, stops alarm sound/vibration, marks alarm as completed, and prevents alarm from resuming

### Requirement: Mission Execution Navigation
The system SHALL provide navigation routes for mission execution flow integrated with go_router.

#### Scenario: Navigation to execution screen
- **WHEN** alarm ringing screen triggers mission start
- **THEN** the system navigates to `/missions/execute` with mission type and configuration as parameters

#### Scenario: Navigation to success screen
- **WHEN** mission completes successfully
- **THEN** the system navigates to `/missions/success` and dismisses alarm

#### Scenario: Navigation back to alarm on timeout
- **WHEN** idle timer expires during mission
- **THEN** the system navigates back to alarm ringing screen and resumes alarm sound

