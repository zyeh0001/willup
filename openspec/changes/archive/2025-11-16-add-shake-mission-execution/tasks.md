# Implementation Tasks

## 1. Shake Detector Service
- [x] 1.1 Create `lib/features/missions/services/shake_detector_service.dart`
- [x] 1.2 Import `shake` package
- [x] 1.3 Implement `ShakeDetectorService` class with shake counting
- [x] 1.4 Add `startListening(Function(int) onShakeDetected)` method
- [x] 1.5 Add `stopListening()` method for cleanup
- [x] 1.6 Track shake count and call callback on each shake detection
- [x] 1.7 Use configurable sensitivity threshold from ShakeMission model

## 2. Shake Execution Screen
- [x] 2.1 Create `lib/features/missions/presentation/shake_execution_screen.dart`
- [x] 2.2 Add constructor accepting `alarmId`, `targetCount`, `previewMode` parameters
- [x] 2.3 Initialize shake detector service in initState
- [x] 2.4 Build UI with dark theme:
  - [x] 2.4.1 Center large phone icon (Icons.phone_android or custom image)
  - [x] 2.4.2 Add AnimationController for shake animation (200-300ms duration)
  - [x] 2.4.3 Implement shake animation (rotation/translation using Transform widget)
  - [x] 2.4.4 Display shake count prominently as "X / Y" format below icon
  - [x] 2.4.5 Show instructional text: "Shake your phone!" at top
  - [x] 2.4.6 Optional: Add subtle progress bar or ring around count
  - [x] 2.4.7 Use shake mission theme color (AppColors.missionShake)
- [x] 2.5 Track current shake count in state
- [x] 2.6 Update UI and trigger icon animation on each shake detection
- [x] 2.7 Navigate to success screen when target reached
- [x] 2.8 Integrate with idle timer (30-second timeout) in non-preview mode
- [x] 2.9 Pass `previewMode` parameter to success screen
- [x] 2.10 Cleanup shake detector and animation controller in dispose method

## 3. Router Integration
- [x] 3.1 Update `/missions/execute` route in `lib/app/router.dart`
- [x] 3.2 Add ShakeMission case to execute route
- [x] 3.3 Extract `targetCount` from ShakeMission configuration
- [x] 3.4 Navigate to ShakeExecutionScreen with alarm context
- [x] 3.5 Update `/missions/preview` route for shake missions
- [x] 3.6 Add ShakeMission case to preview route
- [x] 3.7 Pass `previewMode: true` to ShakeExecutionScreen
- [x] 3.8 Replace "not yet implemented" placeholders with actual screen

## 4. Idle Timer Integration
- [x] 4.1 Add idle timer support in ShakeExecutionScreen (following selfie pattern)
- [x] 4.2 Pause alarm when mission starts (non-preview mode only)
- [x] 4.3 Schedule 30-second timeout using NativeAlarmService
- [x] 4.4 Reset timer on each shake detection
- [x] 4.5 Resume alarm and navigate back if timeout occurs
- [x] 4.6 Cancel timeout when mission succeeds
- [x] 4.7 Skip all timeout logic when in preview mode

## 5. Testing & Validation
- [ ] 5.1 Test shake detection with various intensities
- [ ] 5.2 Verify shake count increments correctly
- [ ] 5.3 Test mission completion at target count
- [ ] 5.4 Verify navigation to success screen
- [ ] 5.5 Test preview mode ("Try Now" from missions page)
- [ ] 5.6 Verify preview mode navigates back to missions page
- [ ] 5.7 Test alarm mode with actual alarm context
- [ ] 5.8 Verify alarm dismissal after mission success
- [ ] 5.9 Test idle timer timeout and alarm resume
- [ ] 5.10 Test different shake count configurations (30, 75, 150)
- [x] 5.11 Run `flutter analyze` and fix any issues
- [x] 5.12 Verify dark theme compliance (no hardcoded colors)

## 6. Documentation
- [x] 6.1 Add code comments to ShakeDetectorService
- [x] 6.2 Document shake sensitivity parameter usage
- [x] 6.3 Add comments explaining idle timer integration
- [x] 6.4 Document preview mode behavior
