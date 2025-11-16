# Add Shake Mission Execution

## Why
The shake mission UI is complete in the missions selection screen with configuration options (shake count 30-150), but the execution flow is not implemented. Users cannot shake their phone to dismiss alarms, and the mission configuration (`targetCount`) is not connected to execution logic. This blocks users from using the shake mission feature and prevents alarm dismissal via accelerometer-based shake detection.

## What Changes
- Create shake mission execution screen with real-time shake counter
- Display prominent phone icon/image that animates when user shakes device
- Implement shake animation (200-300ms rotation/translation on each shake)
- Implement shake detection service using `shake` package (already installed)
- Connect `ShakeMission` configuration from alarm model to execution screen
- Add mission execution routing for shake missions (both alarm and preview modes)
- Show shake count as "X / Y" format with visual progress feedback
- Integrate with 30-second idle timer that pauses alarm during mission
- Handle mission success/failure flows with navigation
- Support preview mode for "Try Now" functionality

## Impact
- **Affected specs**: `mission-execution` (ADDED requirements for shake mission)
- **Affected code**:
  - New files:
    - `lib/features/missions/presentation/shake_execution_screen.dart` - Main execution UI
    - `lib/features/missions/services/shake_detector_service.dart` - Shake detection logic
  - Modified files:
    - `lib/app/router.dart` - Add shake mission routes for execute and preview paths
- **Dependencies**:
  - Existing: `shake: ^3.0.0` (already in pubspec.yaml)
  - Existing: `ShakeMission` model with `targetCount` and `sensitivity` parameters
  - Reuses: Mission success screen, idle timer, alarm pause/resume logic from selfie mission
