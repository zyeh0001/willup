# sleep-timer Specification

## Purpose
TBD - created by archiving change add-sleep-timer-background. Update Purpose after archive.
## Requirements
### Requirement: Persist active sleep timer runs
The system SHALL persist the active sleep timer's start time, duration, and audio mode immediately when a timer is started.

#### Scenario: Persist on start
- **WHEN** the user starts the sleep timer
- **THEN** the app saves the timer configuration (start time, duration, audio settings) to durable storage

### Requirement: Stop audio on completion without notification
The system SHALL stop white noise playback and attempt to stop external media when the timer ends, without showing a user notification, even if the app was killed.

#### Scenario: Schedule silent completion on start
- **WHEN** the user starts a sleep timer
- **THEN** the app schedules a background completion action at the target end time that persists across app termination and stops audio without user-visible notification

#### Scenario: Stop cancels scheduled completion
- **WHEN** the user stops the sleep timer early
- **THEN** the scheduled background completion action is canceled

### Requirement: Restore timer on launch
The system SHALL restore any active sleep timer from storage when the app launches, resuming countdown if time remains or marking complete if expired.

#### Scenario: Resume active timer
- **GIVEN** a sleep timer was running when the app was killed
- **WHEN** the app is launched again before the target end time
- **THEN** the timer resumes with the correct remaining time and updates the UI/countdown

#### Scenario: Mark complete if expired
- **GIVEN** a sleep timer was running when the app was killed
- **WHEN** the app is launched after the target end time has passed
- **THEN** the timer is marked complete and the completion notification is not duplicated

### Requirement: Clear persisted state on completion
The system SHALL clear persisted timer state after the timer completes or is stopped early to prevent duplicate runs.

#### Scenario: Clear on completion
- **WHEN** the sleep timer reaches zero
- **THEN** persisted timer state is removed from storage

#### Scenario: Clear on stop
- **WHEN** the user stops the sleep timer early
- **THEN** persisted timer state is removed from storage

