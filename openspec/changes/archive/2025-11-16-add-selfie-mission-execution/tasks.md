# Implementation Tasks

## 1. Add Dependencies
- [ ] 1.1 Update `pubspec.yaml`
  - Add `google_mlkit_face_detection: ^0.12.0` (or latest version)
  - Add `image: ^4.0.0` (or latest version for brightness analysis)
  - Run `flutter pub get`

## 2. Camera Service
- [ ] 2.1 Create `lib/features/missions/services/camera_service.dart`
  - Implement camera initialization with camera selection parameter (front/rear)
  - Add method `initializeCamera(bool useFrontCamera)` - front for selfie, rear for mirror
  - Add photo capture method returning `XFile`
  - Add dispose method for cleanup
  - Handle camera permission checks

## 3. Brightness Analyzer Service
- [ ] 3.1 Create `lib/features/missions/services/brightness_analyzer.dart`
  - Import `image` package
  - Implement `Future<double> calculateBrightness(XFile photo)` method
  - Decode image from XFile bytes
  - Calculate average pixel value across all pixels (R+G+B)/3 per pixel
  - Normalize to 0-1 scale (divide by 255)
  - Return average brightness value

## 4. Selfie Validator Service
- [ ] 4.1 Create `lib/features/missions/services/selfie_validator.dart`
  - Import `google_mlkit_face_detection` and `brightness_analyzer.dart`
  - Create validation result model with `bool success` and `String? errorMessage`
  - Implement `Future<ValidationResult> validate(XFile photo, bool requireMirror)` method
  - **Step 1**: Check brightness using brightness analyzer (must be > 0.6)
  - **Step 2**: Detect faces using ML Kit FaceDetector
  - **Step 3**: Validate exactly 1 face detected (fail if 0 or >1)
  - **Step 4a - Selfie mode** (`requireMirror: false`):
    - Check Euler Y angle < 15° (front-facing)
    - Check smilingProbability > 0.7 (smiling)
  - **Step 4b - Mirror mode** (`requireMirror: true`):
    - Check Euler Y angle between 10° and 45° (slightly sideways)
    - Check face horizontally centered (within 25% of image width from center)
  - Return specific error messages for each validation failure
  - Dispose FaceDetector after use

## 5. Mission Execution Provider
- [ ] 5.1 Create `lib/features/missions/providers/mission_execution_provider.dart`
  - Create Riverpod provider for mission execution state
  - Track mission start time for idle timer
  - Handle mission completion/failure states
  - Integrate with idle timer (30-second timeout)

## 6. Selfie Execution Screen
- [ ] 6.1 Create `lib/features/missions/screens/selfie_execution_screen.dart`
  - Accept `requireMirror` parameter from route
  - Initialize camera service with correct camera (front for selfie, rear for mirror)
  - Build camera preview UI with dark theme
  - Show instructional text based on mode:
    - Selfie: "Smile at the camera"
    - Mirror: "Stand in front of the mirror"
  - Add capture button at bottom center
  - Show loading indicator during validation (brightness + face detection)
  - Display specific error messages from validator (smiling, angle, brightness, etc.)
  - Allow retry on validation failure
  - Integrate camera service and validator
  - Handle navigation to success screen on completion

## 7. Mission Success Screen
- [ ] 7.1 Create `lib/features/missions/screens/mission_success_screen.dart`
  - Build success celebration UI
  - Auto-dismiss alarm when shown
  - Navigate back to home after 2-3 seconds

## 8. Router Integration
- [ ] 8.1 Update `lib/app/router.dart`
  - Add `/missions/execute` route with `requireMirror` boolean parameter
  - Add `/missions/success` route
  - Configure route navigation guards if needed

## 9. Mission Configuration Integration
- [ ] 9.1 Update `lib/features/missions/presentation/missions_page.dart`
  - Modify `_onMissionTap` to create `MissionRequirement.selfie` on save
  - Pass `requireMirror: true` for "mirror" option, `false` for "smile" option
  - Return `MissionRequirement.selfie` object (not Map) when in selection mode
  - Remove UI-only fields (color, icon) from return value

## 10. Idle Timer Integration
- [ ] 10.1 Create or update idle timer service
  - Implement 30-second inactivity detection
  - Trigger alarm resume on timeout
  - Navigate back to alarm ringing screen

## 11. Alarm Integration - Create/Edit Screen
- [ ] 11.1 Update `lib/features/alarm/presentation/create_edit_alarm_screen.dart`
  - Change `_selectedMissions` type from `List<Map<String, dynamic>>` to `List<MissionRequirement>`
  - Update `_addMission()` to receive `MissionRequirement.selfie` from missions page
  - Update `_save()` method line 224 to use `_selectedMissions` instead of `widget.alarm?.missions ?? []`
  - Preserve existing missions when editing: `missions: [...(widget.alarm?.missions ?? []), ..._selectedMissions]`
  - Add mission removal functionality to update `_selectedMissions` list

## 12. Alarm Integration - Ringing Screen
- [ ] 12.1 Update `lib/features/alarm/presentation/alarm_ringing_screen.dart`
  - Update `_goToMissions()` method (currently line 75-78)
  - Get active alarm from alarmsProvider
  - Extract first mission from `alarm.missions` list
  - Navigate to `/missions/execute` with `requireMirror` parameter from `SelfieMission.requireMirror`
  - Pass alarm ID for dismissal after mission success

## 13. Alarm Dismissal Integration
- [ ] 13.1 Update Mission Success Screen
  - Accept alarm ID parameter from route
  - Call alarm service to stop alarm sound/vibration
  - Mark alarm as completed/snoozed in alarm state
  - Ensure alarm doesn't resume after dismissal

## 14. Permission Handling
- [ ] 14.1 Ensure camera permission flow works
  - Check permission before camera initialization
  - Show permission rationale dialog if needed
  - Handle permission denied gracefully

## 15. Testing & Validation
- [ ] 15.1 Manual testing - Selfie mode
  - Test front camera activation
  - Test smile detection (should pass with smile, fail without)
  - Test face angle (should pass when front-facing, fail when sideways)
  - Test brightness (should fail in dark, pass in light)
  - Test no face / multiple faces scenarios
- [ ] 15.2 Manual testing - Mirror mode
  - Test rear camera activation
  - Test face angle detection (should pass at 10°–45°, fail outside)
  - Test horizontal centering (should pass when centered, fail at edges)
  - Test brightness validation
- [ ] 15.3 Manual testing - Complete Alarm Flow
  - Create alarm with selfie mission (both mirror and smile options)
  - Verify mission saved to alarm model correctly
  - Wait for alarm to trigger
  - Verify "Start Mission" button navigates to correct camera (front/rear)
  - Complete mission successfully
  - Verify alarm sound stops and alarm is dismissed
  - Test mission failure and retry flow
- [ ] 15.4 Manual testing - Timeout & Edge Cases
  - Verify idle timer triggers after 30 seconds
  - Verify alarm resumes ringing after timeout
  - Test camera permission flows
  - Test app termination during mission execution
- [ ] 15.5 Code quality
  - Run `dart format .`
  - Run `flutter analyze` and fix issues
  - Verify dark theme compliance (no hardcoded colors)
