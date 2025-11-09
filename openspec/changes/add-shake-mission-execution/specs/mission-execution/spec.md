# Mission Execution Specification Deltas

## ADDED Requirements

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
- **WHEN** user taps "TRY OUT" for shake mission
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
