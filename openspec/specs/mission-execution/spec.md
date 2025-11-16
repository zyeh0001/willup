# mission-execution Specification

## Purpose
TBD - created by archiving change add-shake-mission-execution. Update Purpose after archive.
## Requirements
### Requirement: Shake Mission Execution
The system SHALL provide shake-based mission execution for alarm dismissal.

#### Scenario: User starts shake mission from alarm
- **WHEN** alarm rings and user taps "Start Mission" for shake mission
- **THEN** system navigates to shake execution screen
- **AND** screen displays current shake count and target count
- **AND** shake detector starts listening for phone shakes

#### Scenario: User shakes phone during mission
- **WHEN** user shakes phone during shake mission
- **THEN** system increments shake counter by 1
- **AND** UI shows visual feedback (animation or pulse)
- **AND** idle timer resets to 30 seconds
- **AND** current count displays to user (e.g., "25 / 50")

#### Scenario: User completes shake mission
- **WHEN** shake count reaches target count
- **THEN** system stops shake detector
- **AND** cancels idle timeout
- **AND** navigates to mission success screen
- **AND** alarm is dismissed (in non-preview mode)

#### Scenario: Shake mission timeout
- **WHEN** 30 seconds pass without shake activity
- **THEN** system stops shake detector
- **AND** resumes alarm ringing
- **AND** navigates back to alarm ringing screen
- **AND** user must restart mission to try again

### Requirement: Shake Detection Configuration
The system SHALL support configurable shake count and sensitivity.

#### Scenario: Custom shake count configuration
- **WHEN** user configures shake mission with count of 75
- **THEN** execution screen displays target as 75
- **AND** mission completes when 75 shakes detected

#### Scenario: Shake count range validation
- **WHEN** user configures shake count via slider
- **THEN** system enforces range of 30 to 150 shakes
- **AND** slider increments in steps of 1

#### Scenario: Sensitivity parameter
- **WHEN** shake mission uses sensitivity value from configuration
- **THEN** shake package uses sensitivity to tune shake detection
- **AND** higher sensitivity detects lighter shakes

### Requirement: Shake Mission Preview Mode
The system SHALL support shake mission preview without alarm context.

#### Scenario: User previews shake mission from missions page
- **WHEN** user taps "Try Out" for shake mission
- **THEN** system navigates to shake execution in preview mode
- **AND** shake detection works identically to alarm mode
- **AND** idle timer and alarm pause logic are skipped

#### Scenario: Shake mission preview completion
- **WHEN** user completes shake mission in preview mode
- **THEN** system navigates to success screen with preview flag
- **AND** success screen returns to missions page
- **AND** no alarm dismissal occurs

### Requirement: Shake Mission Visual Feedback
The system SHALL provide real-time visual feedback during shake detection.

#### Scenario: Phone icon display
- **WHEN** shake mission is active
- **THEN** screen displays phone icon or image
- **AND** icon is centered prominently on screen
- **AND** icon uses shake mission theme color

#### Scenario: Phone icon shake animation
- **WHEN** shake is detected
- **THEN** phone icon animates with shake/vibration effect
- **AND** animation duration is brief (200-300ms)
- **AND** animation includes rotation or translation movement
- **AND** animation completes before next shake can be registered

#### Scenario: Shake count display
- **WHEN** shake mission screen loads
- **THEN** screen displays "Shake your phone!" instruction at top
- **AND** displays current shake count prominently in center as "X / Y" format
- **AND** count text is large and easily readable
- **AND** count updates immediately when shake detected
- **AND** count is positioned below or near the phone icon
- **AND** follows dark theme with no hardcoded colors

#### Scenario: Shake count increments on screen
- **WHEN** user performs first shake
- **THEN** count updates from "0 / 50" to "1 / 50"
- **AND** count increments by 1 for each subsequent shake
- **AND** count text updates synchronously with shake detection

#### Scenario: Visual progress indicator
- **WHEN** user shakes phone
- **THEN** progress is shown via count text or optional progress bar
- **AND** progress updates in real-time
- **AND** completion is visually clear when target reached

### Requirement: Sequential Mission Progression
The system SHALL execute multiple missions sequentially when an alarm has more than one mission configured, requiring the user to complete all missions before the alarm is dismissed.

#### Scenario: User completes first of three missions
- **GIVEN** an alarm with 3 missions (selfie, voice, shake)
- **WHEN** user completes the first mission (selfie)
- **THEN** system navigates to second mission execution screen (voice)
- **AND** alarm remains paused (not dismissed)

#### Scenario: User completes all missions
- **GIVEN** an alarm with 3 missions configured
- **WHEN** user completes the third and final mission
- **THEN** system navigates to success screen
- **AND** alarm is dismissed
- **AND** alarm sound stops

#### Scenario: User times out on second mission
- **GIVEN** an alarm with 3 missions where user completed first mission
- **WHEN** user times out (30s inactivity) on second mission
- **THEN** system cancels mission execution
- **AND** alarm resumes ringing
- **AND** user returns to alarm ringing screen
- **AND** progress resets (next "Start Mission" will start from first mission again)

### Requirement: Mission Progress Indicator
The system SHALL display the current mission number and total mission count during mission execution.

#### Scenario: User views progress during second mission
- **GIVEN** an alarm with 3 missions configured
- **WHEN** user is executing the second mission
- **THEN** screen displays "Mission 2 of 3"

#### Scenario: Single mission alarm
- **GIVEN** an alarm with 1 mission configured
- **WHEN** user executes the mission
- **THEN** progress indicator shows "Mission 1 of 1" OR is hidden

### Requirement: Mission Index Tracking
The system SHALL track the current mission index throughout the execution flow to support sequential progression.

#### Scenario: Navigate to first mission
- **GIVEN** user clicks "Start Mission" on alarm ringing screen
- **WHEN** alarm has multiple missions configured
- **THEN** system navigates to first mission (index 0)
- **AND** passes all missions and current index to execution screen

#### Scenario: Navigate to next mission after completion
- **GIVEN** user completes mission at index N
- **WHEN** missions remain (N+1 exists)
- **THEN** system navigates to mission at index N+1
- **AND** passes updated mission index

#### Scenario: Check for completion
- **GIVEN** user completes mission at index N
- **WHEN** no missions remain (N+1 does not exist)
- **THEN** system navigates to success screen
- **AND** dismisses alarm

### Requirement: Independent Mission Timeouts
The system SHALL apply the 30-second inactivity timeout independently to each mission in the sequence.

#### Scenario: Timeout resets between missions
- **GIVEN** user completes first mission after 25 seconds
- **WHEN** second mission starts
- **THEN** timeout timer resets to 30 seconds for second mission
- **AND** previous mission time does not carry over

#### Scenario: Timeout during any mission
- **GIVEN** user is executing mission N (where N can be 1, 2, or 3)
- **WHEN** 30 seconds of inactivity elapse
- **THEN** system resumes alarm ringing
- **AND** progress resets (next attempt starts from first mission)

### Requirement: Multi-Mission Type Support
The system SHALL support executing different mission types in sequence (selfie, voice, shake) based on alarm configuration.

#### Scenario: Mixed mission types
- **GIVEN** an alarm with missions [selfie, voice, shake] configured
- **WHEN** user completes selfie mission
- **THEN** system navigates to voice mission execution screen
- **WHEN** user completes voice mission
- **THEN** system navigates to shake mission execution screen

#### Scenario: Same mission type repeated
- **GIVEN** an alarm with missions [selfie, selfie, shake] configured
- **WHEN** user completes first selfie mission
- **THEN** system navigates to second selfie mission execution screen
- **AND** user must complete another selfie validation

### Requirement: Mission Orchestration Service
The system SHALL provide a mission orchestrator service to manage progression logic and determine next mission navigation.

#### Scenario: Get next mission
- **GIVEN** an alarm with missions [M1, M2, M3]
- **WHEN** orchestrator checks for next mission after index 0
- **THEN** returns mission M2 (index 1)
- **AND** indicates more missions remain

#### Scenario: Check completion status
- **GIVEN** an alarm with 3 missions
- **WHEN** orchestrator checks for next mission after index 2
- **THEN** returns null (no more missions)
- **AND** indicates all missions complete

