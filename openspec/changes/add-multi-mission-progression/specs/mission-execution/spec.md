# Mission Execution

## ADDED Requirements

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
