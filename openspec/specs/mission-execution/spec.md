## ADDED Requirements

### Requirement: Alarm Config Saved Before Pause
The system SHALL save alarm configuration for timeout resume BEFORE pausing the alarm.

#### Scenario: Mission screen saves config before pause
- **WHEN** mission execution screen initializes (non-preview mode)
- **THEN** system first awaits AlarmConfigSaver.saveFromProvider
- **AND** then pauses the alarm
- **AND** config is guaranteed to exist before timeout timer starts

#### Scenario: Timeout fires after config saved
- **WHEN** 30-second timeout fires
- **AND** native MissionTimeoutReceiver needs alarm config
- **THEN** config exists in SharedPreferences
- **AND** alarm resumes with correct sound, vibration, and volume settings

### Requirement: Mission Index Bounds Validation
The system SHALL validate mission index bounds before accessing missions list.

#### Scenario: Valid mission index
- **WHEN** mission orchestrator receives currentIndex of 1
- **AND** missions list has 3 missions
- **THEN** system proceeds with mission at index 1
- **AND** no error occurs

#### Scenario: Invalid mission index (out of bounds)
- **WHEN** mission orchestrator receives currentIndex of 5
- **AND** missions list has 3 missions
- **THEN** system detects out-of-bounds condition
- **AND** logs error
- **AND** treats as completion (navigates to success screen)
- **AND** does not crash

#### Scenario: Negative mission index
- **WHEN** mission orchestrator receives currentIndex of -1
- **THEN** system detects invalid index
- **AND** logs error
- **AND** treats as first mission (index 0)

### Requirement: Config Cleanup After Mission Success
The system SHALL clear saved alarm config after mission completes successfully.

#### Scenario: All missions completed
- **WHEN** user completes final mission
- **AND** system navigates to success screen
- **THEN** AlarmConfigSaver.clearForAlarm is called
- **AND** config entry removed from SharedPreferences
- **AND** no stale config remains

#### Scenario: Mission success in multi-mission alarm
- **WHEN** user completes mission 2 of 3
- **THEN** config is NOT cleared (still needed for potential timeout)
- **WHEN** user completes mission 3 of 3 (final)
- **THEN** config IS cleared

## MODIFIED Requirements

### Requirement: Shake Mission Execution
The system SHALL provide shake-based mission execution for alarm dismissal.

#### Scenario: User starts shake mission from alarm
- **WHEN** alarm rings and user taps "Start Mission" for shake mission
- **THEN** system first saves alarm config for timeout
- **AND** then navigates to shake execution screen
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
- **AND** native receiver resumes alarm using saved config
- **AND** navigates back to alarm ringing screen
- **AND** user must restart mission to try again

### Requirement: Independent Mission Timeouts
The system SHALL apply the 30-second inactivity timeout independently to each mission in the sequence.

#### Scenario: Timeout resets between missions
- **GIVEN** user completes first mission after 25 seconds
- **WHEN** second mission starts
- **THEN** timeout timer resets to 30 seconds for second mission
- **AND** previous mission time does not carry over
- **AND** alarm config remains saved (not cleared between missions)

#### Scenario: Timeout during any mission
- **GIVEN** user is executing mission N (where N can be 1, 2, or 3)
- **WHEN** 30 seconds of inactivity elapse
- **THEN** native receiver resumes alarm using saved config
- **AND** progress resets (next attempt starts from first mission)
- **AND** config is preserved for next attempt
