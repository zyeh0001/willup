# Implementation Tasks

## 1. Mission Orchestrator Service
- [x] 1.1 Create `lib/features/missions/services/mission_orchestrator.dart`
- [x] 1.2 Implement `getNextMission(List<MissionRequirement> missions, int currentIndex)` method
- [x] 1.3 Implement `isLastMission(List<MissionRequirement> missions, int currentIndex)` method
- [x] 1.4 Implement `getMissionTypeRoute(MissionRequirement mission)` to return appropriate execution route

## 2. Update Alarm Ringing Screen
- [x] 2.1 Modify `_goToMissions()` in `alarm_ringing_screen.dart` to pass all missions list
- [x] 2.2 Pass `missionIndex: 0` when navigating to first mission
- [x] 2.3 Pass `totalMissions` count for progress indicator

## 3. Update Mission Execution Screen (Selfie)
- [x] 3.1 Add `missionIndex` and `totalMissions` parameters to `SelfieExecutionScreen` widget
- [x] 3.2 Add mission progress indicator UI ("Mission X of Y") in app bar or header
- [x] 3.3 Modify `_captureAndValidate()` success flow to check for next mission using orchestrator
- [x] 3.4 Navigate to next mission execution screen if missions remain
- [x] 3.5 Navigate to success screen only if last mission completes
- [x] 3.6 Pass `missions`, `currentIndex + 1`, and `alarmId` when navigating to next mission

## 4. Update Mission Success Screen
- [x] 4.1 Add check in `_dismissAlarm()` to only dismiss if final mission (receive `isFinalMission` parameter)
- [x] 4.2 Modify navigation to only go to home after alarm dismissal
- [x] 4.3 Update success message to differentiate between "Mission Complete!" (intermediate) and "All Missions Complete!" (final)

## 5. Update Router Configuration
- [x] 5.1 Update mission execution route in `router.dart` to accept optional `missionIndex` and `totalMissions` parameters
- [x] 5.2 Update mission success route to accept `isFinalMission` parameter
- [x] 5.3 Ensure route parameters properly passed through navigation extra data

## 6. Testing and Validation
- [ ] 6.1 Test single mission alarm (should work as before)
- [ ] 6.2 Test two mission alarm (selfie → selfie)
- [ ] 6.3 Test three mission alarm (mixed types if voice/shake implemented)
- [ ] 6.4 Test timeout on first mission (progress resets)
- [ ] 6.5 Test timeout on second mission (progress resets)
- [ ] 6.6 Test timeout on third mission (progress resets)
- [ ] 6.7 Verify alarm only dismisses after final mission completion
- [ ] 6.8 Verify 30-second timer resets between missions

## 7. UI/UX Polish
- [ ] 7.1 Add transition animation between missions (optional)
- [ ] 7.2 Ensure mission progress indicator is visible but not intrusive
- [ ] 7.3 Test different screen sizes for progress indicator layout
