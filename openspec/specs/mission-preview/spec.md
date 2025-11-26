# mission-preview Specification

## Purpose
Enables users to test and preview missions before adding them to alarms. This capability allows users to understand how each mission type works, test difficulty settings, and build confidence in choosing the right missions for their wake-up routine. Preview mode executes missions identically to alarm mode but without affecting alarm state or dismissal.
## Requirements
### Requirement: Mission Preview Mode
The system SHALL provide a preview mode that allows users to test missions before adding them to alarms.

#### Scenario: User tries out Selfie mission from missions page
- **WHEN** user taps "Try Out" button in Selfie mission detail modal
- **THEN** system navigates to Selfie execution screen in preview mode
- **AND** mission executes with current configuration (smile or mirror requirement)
- **AND** camera, idle timer, and validation work identically to alarm mode

#### Scenario: Preview mission completion
- **WHEN** user successfully completes mission in preview mode
- **THEN** system shows mission success screen
- **AND** success screen navigates back to missions page (not alarm dismissal)
- **AND** user sees success feedback confirming mission completion

#### Scenario: User tries out Shake mission from missions page
- **WHEN** user taps "Try Out" button in Shake mission detail modal
- **THEN** system navigates to Shake execution screen in preview mode
- **AND** mission executes with configured shake count setting
- **AND** shake detection works identically to alarm mode

#### Scenario: User tries out Shape mission from missions page
- **WHEN** user taps "Try Out" button in Shape mission detail modal
- **THEN** system navigates to Shape execution screen in preview mode
- **AND** mission executes with configured shape types and passing score
- **AND** shape validation works identically to alarm mode

### Requirement: Preview Configuration Extraction
The system SHALL extract current mission configuration when launching preview mode.

#### Scenario: Selfie mission with mirror requirement
- **WHEN** user selects "mirror" option and taps "Try Out"
- **THEN** system creates SelfieMission with `requireMirror: true`
- **AND** preview execution enforces mirror validation

#### Scenario: Selfie mission with smile requirement
- **WHEN** user selects "smile" option and taps "Try Out"
- **THEN** system creates SelfieMission with `requireMirror: false`
- **AND** preview execution enforces smile validation

#### Scenario: Shake mission with custom count
- **WHEN** user sets shake count to 75 and taps "Try Out"
- **THEN** system creates ShakeMission with `targetCount: 75`
- **AND** preview execution requires 75 shakes to complete

#### Scenario: Shape mission with custom configuration
- **WHEN** user configures shapes [circle, triangle] with 80% passing score and taps "Try Out"
- **THEN** system creates ShapeMission with `eligibleShapes: [circle, triangle]` and `passingScore: 0.8`
- **AND** preview execution randomly selects one of the configured shapes
- **AND** preview execution requires 80% accuracy to pass

### Requirement: Preview Mode Isolation
The system SHALL ensure preview mode does not affect alarm state or dismissal.

#### Scenario: Preview mode does not dismiss alarms
- **WHEN** user completes mission in preview mode
- **THEN** no alarm dismissal occurs
- **AND** user returns to missions page

#### Scenario: Alarm mode still dismisses alarms
- **WHEN** user completes mission during alarm ringing (not preview mode)
- **THEN** alarm is dismissed
- **AND** user sees success screen with alarm-specific messaging

### Requirement: Preview Route
The system SHALL provide a dedicated preview route for mission testing.

#### Scenario: Preview route accepts mission configuration
- **WHEN** system navigates to `/missions/preview`
- **THEN** route accepts mission configuration via `extra` parameter
- **AND** route includes mission type, settings, and preview flag

#### Scenario: Preview route redirects to correct execution screen
- **WHEN** preview route receives SelfieMission configuration
- **THEN** route navigates to SelfieExecutionScreen with `previewMode: true`

#### Scenario: Future mission types supported
- **WHEN** Shape or Photo mission preview is implemented
- **THEN** preview route automatically supports new mission types
- **AND** route architecture requires no changes for new mission types

