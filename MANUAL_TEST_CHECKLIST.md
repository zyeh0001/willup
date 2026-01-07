# Manual Test Checklist for Recent Refactorings

This checklist covers manual testing for the recent code quality improvements and refactorings completed on 2026-01-07.

## Recent Refactorings Summary
1. Fixed 10 BuildContext async gap warnings
2. Optimized const keyword placement
3. Fixed navigation flag cleanup in alarm screen
4. Optimized CustomPainter shouldRepaint in shape drawing canvas

---

## 1. Alarm Ringing Screen Tests

### Test Case 1.1: Basic Alarm Ringing Flow
**Related Fix**: BuildContext async gap fixes in `alarm_ringing_screen.dart`

**Steps**:
1. Create a new alarm without missions
2. Set alarm time to 1 minute from now
3. Wait for alarm to ring
4. Verify alarm ringing screen appears

**Expected Results**:
- ✅ Screen displays with time, quote, and weather
- ✅ "Dismiss Alarm" button is visible
- ✅ No crashes or navigation errors
- ✅ Back button is disabled

---

### Test Case 1.2: Alarm with Missions
**Related Fix**: BuildContext async gap fixes, navigation flag cleanup

**Steps**:
1. Create alarm with 1-3 missions (selfie, shake, or shape)
2. Set alarm time to 1 minute from now
3. Wait for alarm to ring
4. Click "Start Mission" button
5. Complete the mission
6. Return to alarm list

**Expected Results**:
- ✅ "Start Mission" button appears (not "Dismiss Alarm")
- ✅ Navigation to mission screen works smoothly
- ✅ No duplicate navigation or crashes
- ✅ Mission completion dismisses alarm properly

---

### Test Case 1.3: Snooze Functionality
**Related Fix**: BuildContext async gap fixes, navigation flag cleanup

**Steps**:
1. Create alarm with snooze enabled (5 min interval, 3 max)
2. Set alarm time to 1 minute from now
3. Wait for alarm to ring
4. Click "Snooze" button
5. Verify snackbar shows "Snoozed for 5 minutes"
6. Wait for snoozed alarm to ring again

**Expected Results**:
- ✅ Snooze button visible when snooze is enabled
- ✅ Snackbar appears without crashes
- ✅ Navigation back to alarm list works
- ✅ Alarm rings again after snooze interval
- ✅ Snooze count decrements correctly

---

### Test Case 1.4: Rapid Button Tapping (Race Condition Test)
**Related Fix**: Navigation flag cleanup preventing deadlocks

**Steps**:
1. Create alarm without missions
2. Set alarm time to 1 minute from now
3. Wait for alarm to ring
4. Rapidly tap "Dismiss Alarm" button 5-10 times quickly

**Expected Results**:
- ✅ Only one navigation occurs (no duplicate actions)
- ✅ No crashes or errors
- ✅ No frozen UI or unresponsive state
- ✅ Button becomes disabled after first press

---

## 2. Shape Mission Drawing Tests

### Test Case 2.1: Draw Circle
**Related Fix**: Optimized CustomPainter shouldRepaint

**Steps**:
1. Create alarm with shape mission (circle enabled)
2. Trigger alarm and start mission
3. Draw a circle on the canvas
4. Observe drawing performance

**Expected Results**:
- ✅ Drawing is smooth (60 FPS, no lag)
- ✅ Line follows finger/cursor precisely
- ✅ No stuttering or frame drops
- ✅ Validation feedback appears instantly (<100ms)

---

### Test Case 2.2: Draw Triangle
**Related Fix**: Optimized CustomPainter shouldRepaint

**Steps**:
1. Create alarm with shape mission (triangle enabled)
2. Trigger alarm and start mission
3. Draw a triangle on the canvas
4. Observe drawing performance

**Expected Results**:
- ✅ Drawing is smooth throughout
- ✅ Target shape guide is visible
- ✅ No performance degradation
- ✅ Validation works correctly

---

### Test Case 2.3: Draw Square
**Related Fix**: Optimized CustomPainter shouldRepaint

**Steps**:
1. Create alarm with shape mission (square enabled)
2. Trigger alarm and start mission
3. Draw a square on the canvas
4. Try multiple attempts (fail and retry)

**Expected Results**:
- ✅ Canvas clears properly between attempts
- ✅ Performance stays consistent across retries
- ✅ No memory leaks or slowdowns
- ✅ Guide shape renders correctly

---

### Test Case 2.4: Rapid Drawing (Performance Stress Test)
**Related Fix**: Optimized CustomPainter shouldRepaint

**Steps**:
1. Create alarm with shape mission
2. Trigger alarm and start mission
3. Draw very quickly and frantically on canvas
4. Clear and retry multiple times rapidly

**Expected Results**:
- ✅ No frame drops even with rapid input
- ✅ Canvas remains responsive
- ✅ No UI freezes or crashes
- ✅ Memory usage stays stable

---

## 3. Mode Session Tests

### Test Case 3.1: Toggle Do Not Disturb
**Related Fix**: BuildContext async gap fixes in `mode_session_screen.dart`

**Steps**:
1. Start any mode (Sleep or Focus)
2. In mode session screen, tap "Do Not Disturb" option
3. Toggle DND on and off

**Expected Results**:
- ✅ Snackbar appears after toggle without crashes
- ✅ Settings action button works if permission needed
- ✅ No navigation errors
- ✅ Toggle state updates correctly

---

### Test Case 3.2: Stop Mode Session
**Related Fix**: BuildContext async gap fixes

**Steps**:
1. Start a mode without strict mode
2. Let it run for 30 seconds
3. Tap "Stop Session" button

**Expected Results**:
- ✅ Mode stops correctly
- ✅ Navigation back to modes list works
- ✅ No crashes or errors
- ✅ Snackbar (if any) appears properly

---

## 4. Mode Settings Tests

### Test Case 4.1: Enable Schedule with Permission Request
**Related Fix**: BuildContext async gap fixes in `mode_setting_screen.dart`

**Steps**:
1. Edit a mode
2. Toggle schedule ON (if notification permission not granted)
3. Grant or deny permission in system dialog

**Expected Results**:
- ✅ Permission dialog appears
- ✅ Snackbar shows appropriate message
- ✅ No crashes regardless of grant/deny
- ✅ Schedule toggle reflects permission state

---

### Test Case 4.2: Quick Toggle Schedule Multiple Times
**Related Fix**: BuildContext async gap fixes

**Steps**:
1. Edit a mode
2. Rapidly toggle schedule ON/OFF 5 times
3. Observe behavior

**Expected Results**:
- ✅ No crashes or errors
- ✅ Snackbars don't stack up uncontrollably
- ✅ Final state is correct
- ✅ No memory leaks

---

## 5. Sleep Timer Tests

### Test Case 5.1: Media Permission Dialog
**Related Fix**: BuildContext async gap fixes in `sleep_timer_page.dart`

**Steps**:
1. Open sleep timer feature
2. If media control permission dialog appears, interact with it
3. Grant or deny permission

**Expected Results**:
- ✅ Dialog appears without crashes
- ✅ Navigation works after permission grant/deny
- ✅ No context-related errors
- ✅ App continues to function normally

---

## 6. Sound Picker Modal Tests

### Test Case 6.1: Select Local Music
**Related Fix**: BuildContext async gap fixes in `sound_picker_modal.dart`

**Steps**:
1. Create/edit an alarm
2. Tap on alarm sound option
3. Select "Your Music" option
4. Pick a music file from device

**Expected Results**:
- ✅ File picker appears
- ✅ After selection, modal closes smoothly
- ✅ No crashes or navigation errors
- ✅ Selected music is saved

---

## 7. Widget Rendering Tests

### Test Case 7.1: Alarm Ringing Screen Loading State
**Related Fix**: Const keyword optimization

**Steps**:
1. Trigger an alarm
2. Observe the loading indicator (if any)
3. Watch screen render

**Expected Results**:
- ✅ Screen renders quickly
- ✅ No unnecessary rebuilds visible
- ✅ Smooth transitions
- ✅ Loading indicator (if present) shows briefly

---

## 8. General Stability Tests

### Test Case 8.1: App State Transitions
**Steps**:
1. Start app
2. Create alarm
3. Go to modes
4. Start a mode
5. Return to alarms
6. Trigger alarm
7. Complete mission
8. Force close app
9. Reopen app

**Expected Results**:
- ✅ No crashes at any transition
- ✅ State persists correctly
- ✅ Navigation works smoothly
- ✅ No memory leaks

---

### Test Case 8.2: Background/Foreground Transitions
**Steps**:
1. Trigger an alarm
2. While alarm is ringing, go to home screen
3. Return to app
4. Start a mission
5. Go to home screen
6. Return to app

**Expected Results**:
- ✅ Alarm continues ringing
- ✅ Mission state preserved
- ✅ No crashes on resume
- ✅ UI updates correctly

---

## Testing Checklist Summary

### Critical Tests (Must Pass)
- [ ] Test 1.2: Alarm with missions navigation
- [ ] Test 1.3: Snooze functionality
- [ ] Test 1.4: Rapid button tapping (race condition)
- [ ] Test 2.1-2.4: Shape drawing performance
- [ ] Test 3.1: DND toggle
- [ ] Test 8.1: App state transitions

### Important Tests (Should Pass)
- [ ] Test 1.1: Basic alarm ringing
- [ ] Test 4.1: Schedule permission request
- [ ] Test 6.1: Sound picker modal
- [ ] Test 8.2: Background/foreground

### Nice-to-Have Tests (Good to Pass)
- [ ] Test 2.4: Performance stress test
- [ ] Test 4.2: Quick toggle schedule
- [ ] Test 7.1: Loading state

---

## Reporting Issues

If you find any issues during testing, please note:
1. **Test Case Number**
2. **Steps to Reproduce**
3. **Expected Behavior**
4. **Actual Behavior**
5. **Device/Emulator Details**
6. **Screenshots/Logs** (if available)

---

## Notes
- All tests should be performed on both **Android** and **iOS** if possible
- Test on real devices as well as emulators for best coverage
- Pay special attention to navigation and async operations
- Watch for memory leaks during repeated operations
- Note any performance degradation over time

---

**Last Updated**: 2026-01-07
**Related Commits**:
- `e5cabef` - Fixed BuildContext async gaps
- `04e1ade` - Optimized const keywords
- `dd69035` - Fixed navigation flags
- `3e76f9d` - Optimized CustomPainter
