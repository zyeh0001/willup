# Add Selfie Mission Execution

## Why
The selfie mission UI is complete in the missions selection screen, but the execution flow is not yet implemented. Users cannot actually take selfies to dismiss alarms, and the mission configuration (mirror requirement) is not connected to execution logic or data models. This blocks users from using the selfie mission feature and prevents alarm dismissal via on-device face detection validation.

## What Changes
- Create selfie mission execution screen with camera preview and capture (front camera for selfie, rear camera for mirror)
- Implement camera service for photo capture with camera selection
- Connect `SelfieMission` configuration from alarm model to execution screen
- Add mission execution routing and navigation flow
- **Implement on-device face detection validation using `google_mlkit_face_detection`** (no API key, fully offline)
- Add brightness validation using `image` package (average pixel value > 0.6)
- Implement two validation modes:
  - **Selfie mode** (`requireMirror: false`): Exactly 1 face, front-facing (Euler Y < 15°), smiling (probability > 0.7), brightness > 0.6
  - **Mirror selfie mode** (`requireMirror: true`): Exactly 1 face, slightly sideways (Euler Y 10°–45°), centered horizontally (within 25% of width), brightness > 0.6
- Integrate with 30-second idle timer that pauses alarm during mission
- Update missions configuration UI to save `MissionRequirement.selfie` to alarm model
- Handle mission success/failure flows with navigation and specific validation error messages

## Impact
- **Affected specs**: `missions` (new capability spec)
- **Affected code**:
  - New files:
    - `lib/features/missions/screens/selfie_execution_screen.dart`
    - `lib/features/missions/services/camera_service.dart`
    - `lib/features/missions/services/selfie_validator.dart` (ML Kit + brightness validation)
    - `lib/features/missions/services/brightness_analyzer.dart` (image pixel analysis)
    - `lib/features/missions/providers/mission_execution_provider.dart`
  - Modified files:
    - `lib/features/missions/presentation/missions_page.dart` - Return `MissionRequirement.selfie` instead of Map
    - `lib/features/alarm/presentation/create_edit_alarm_screen.dart` - Convert mission data and save to alarm model
    - `lib/features/alarm/presentation/alarm_ringing_screen.dart` - Navigate to mission execution with alarm's mission config
    - `lib/app/router.dart` - Add mission execution routes
    - `pubspec.yaml` - Add `google_mlkit_face_detection` and `image` packages
- **Dependencies**:
  - **NEW**: `google_mlkit_face_detection` (on-device face detection)
  - **NEW**: `image` (brightness pixel analysis)
  - Existing: `camera`, `permission_handler`, `MissionRequirement.selfie` model
