# Implementation Tasks

## 1. Router Configuration
- [x] 1.1 Add `/missions/preview` route to `router.dart`
- [x] 1.2 Route accepts mission configuration and type parameters
- [x] 1.3 Route navigates to appropriate execution screen based on mission type
- [x] 1.4 Pass `previewMode: true` flag to execution screens

## 2. Mission Preview Navigation
- [x] 2.1 Update `missions_page.dart` `onTryOut` callback to navigate to preview route
- [x] 2.2 Extract current configuration (shake count, selfie option) from GlobalKey state
- [x] 2.3 Create appropriate MissionRequirement object based on mission type
- [x] 2.4 Pass mission configuration to preview route via extra parameter

## 3. Selfie Execution Screen Preview Mode
- [x] 3.1 Add optional `previewMode` boolean parameter to `SelfieExecutionScreen` (defaults to false)
- [x] 3.2 Pass `previewMode` to `MissionSuccessScreen` navigation
- [x] 3.3 Ensure idle timer and camera logic work identically in preview mode

## 4. Mission Success Screen Preview Mode
- [x] 4.1 Add optional `previewMode` boolean parameter to `MissionSuccessScreen` (defaults to false)
- [x] 4.2 When `previewMode` is true, navigate back to `/missions` instead of dismissing alarm
- [x] 4.3 Show appropriate success message for preview completion
- [x] 4.4 Keep existing alarm dismissal logic when `previewMode` is false

## 5. Testing & Validation
- [x] 5.1 Verify Selfie preview mode works end-to-end (missions page → execution → success → back to missions)
- [x] 5.2 Verify configuration settings are respected (mirror requirement, shake count)
- [x] 5.3 Verify normal alarm flow still works (no regression)
- [x] 5.4 Test with both Selfie configurations (smile vs mirror)
- [x] 5.5 Prepare for future Voice and Shake mission preview support (code structure allows easy extension)

## 6. Documentation
- [x] 6.1 Update code comments in affected files
- [x] 6.2 Document preview mode parameter usage
