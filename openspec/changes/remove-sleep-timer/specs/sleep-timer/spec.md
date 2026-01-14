## REMOVED Requirements

### Requirement: Persist active sleep timer runs
**Reason**: Sleep timer functionality has been integrated into Modes feature. Users can create a Sleep mode with timer-only duration and white noise settings.
**Migration**: Users should use Modes > Sleep Mode for timed audio playback with automatic stop.

### Requirement: Stop audio on completion without notification
**Reason**: Sleep timer functionality has been integrated into Modes feature.
**Migration**: Mode session completion handles audio stop automatically.

### Requirement: Restore timer on launch
**Reason**: Sleep timer functionality has been integrated into Modes feature.
**Migration**: Mode session persistence handles timer restoration.

### Requirement: Clear persisted state on completion
**Reason**: Sleep timer functionality has been integrated into Modes feature.
**Migration**: Mode session handles state cleanup on completion.
