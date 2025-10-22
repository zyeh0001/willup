# Quickstart: Alarm Missions (Phase 1)

**Date**: 2025-10-22
**Feature**: Mission-based alarm dismissal with photo missions
**Purpose**: End-to-end user acceptance scenarios for manual testing

---

## Prerequisites

Before running these scenarios:
1. Flutter app running on physical device (camera required)
2. App has camera permission granted (Settings > App > Permissions)
3. At least one alarm exists in the app
4. Device has available storage space

---

## Scenario 1: Add Mirror Photo Mission to Alarm (Happy Path)

**Goal**: Verify user can add a mission to an alarm and configure it

**Steps**:
1. Launch WillUp app
2. Tap "Missions" button on home screen
   - **Expected**: Mission Selection page appears with dark theme (#121212 background)
   - **Expected**: Single mission card visible: "Take a Photo in Front of a Mirror" with camera icon
3. Tap the "Take a Photo in Front of a Mirror" card
   - **Expected**: Bottom sheet modal slides up from bottom
   - **Expected**: Sheet shows mission name, description, and 2 configuration options:
     - "Take a selfie yourself"
     - "Take a photo in front of a mirror"
4. Select "Take a photo in front of a mirror" option
   - **Expected**: Option highlights with primary teal color (#77DAC8)
5. Tap "Try Out" button
   - **Expected**: Camera permission dialog appears (if not already granted)
6. Grant camera permission
   - **Expected**: Camera preview appears full-screen
   - **Expected**: Progress bar visible at top edge showing 30-second countdown
7. Take a photo using camera
   - **Expected**: Photo captured, progress bar resets to 30 seconds (FR-028)
   - **Expected**: Success message appears briefly
8. Observe completion
   - **Expected**: Returns to mission details bottom sheet
   - **Expected**: "Confirm" button still available
9. Tap "Confirm" button
   - **Expected**: Mission saved (confirmation message)
   - **Expected**: Returns to previous screen (Missions page or alarm edit)

**Acceptance Criteria**:
- ✓ Mission selection page displays correctly with grid layout
- ✓ Bottom sheet shows mission details and config options
- ✓ Camera permission requested on "Try Out" tap (FR-035)
- ✓ Photo capture works, idle timer resets on camera interaction (FR-028 clarification)
- ✓ Mission can be confirmed and saved
- ✓ All UI uses dark theme colors (no hardcoded colors)

---

## Scenario 2: Camera Permission Denied

**Goal**: Verify fallback behavior when user denies camera permission (FR-036)

**Steps**:
1. Launch WillUp app
2. Navigate to Mission Selection page (tap "Missions" button)
3. Tap "Take a Photo in Front of a Mirror" card
4. Bottom sheet appears, tap "Try Out" button
5. When camera permission dialog appears, tap "Deny"
   - **Expected**: Permission denied, bottom sheet closes
   - **Expected**: App navigates back to Mission Selection page (FR-036)
   - **Expected**: SnackBar appears: "Camera permission required. Please select a different mission or enable permission in settings."
6. Verify still on Mission Selection page
   - **Expected**: User can select different missions (if available) or retry

**Acceptance Criteria**:
- ✓ Permission denial handled gracefully (FR-036)
- ✓ User routed back to mission selection (not stuck)
- ✓ Error message clear and actionable

---

## Scenario 3: Alarm Rings with Mission - Complete Successfully

**Goal**: Verify mission execution during real alarm with success flow

**Prerequisites**: Create an alarm with mirror photo mission assigned, set for 1 minute from now

**Steps**:
1. Wait for alarm to trigger at scheduled time
   - **Expected**: Alarm Ringing page appears full-screen
   - **Expected**: Alarm sound playing
   - **Expected**: "Start Mission" button visible (FR-018)
   - **Expected**: Back button disabled (cannot dismiss)
2. Tap "Start Mission" button
   - **Expected**: Alarm sound pauses immediately (FR-024)
   - **Expected**: Navigates to Mission Execution page (camera UI)
   - **Expected**: Progress bar at top showing 30-second countdown (FR-026)
3. Wait 10 seconds without interacting
   - **Expected**: Countdown decreases to 20 seconds
   - **Expected**: Camera preview still active
4. Take a photo
   - **Expected**: Photo captured
   - **Expected**: Countdown resets to 30 seconds (FR-028)
5. Submit photo (tap "Submit" or equivalent)
   - **Expected**: Validation succeeds (any photo = success in Phase 1, FR-039)
   - **Expected**: Alarm sound stops completely (FR-032)
   - **Expected**: Navigates to Success page (FR-033)
6. Success page appears
   - **Expected**: Shows success message: "Mission Complete! Alarm dismissed."
   - **Expected**: "Done" button visible
   - **Expected**: Back button disabled
7. Tap "Done" button
   - **Expected**: Returns to home screen / alarms list (FR-034)
   - **Expected**: Alarm no longer ringing

**Acceptance Criteria**:
- ✓ Alarm pauses when mission starts (FR-024)
- ✓ Idle timer resets on photo capture (FR-028 clarification: camera actions reset timer)
- ✓ Photo validation succeeds (FR-039: any photo = success)
- ✓ Alarm stops on mission completion (FR-032)
- ✓ Success page appears (FR-033)
- ✓ User can exit normally (FR-034)

---

## Scenario 4: Alarm Rings with Mission - Idle Timeout

**Goal**: Verify 30-second idle timeout behavior during mission execution (FR-029, FR-030)

**Prerequisites**: Create an alarm with mission, set for 1 minute from now

**Steps**:
1. Wait for alarm to trigger
2. Tap "Start Mission" button
   - **Expected**: Alarm pauses, mission execution page appears
   - **Expected**: Progress bar shows 30-second countdown
3. **Do NOT interact with camera** for 30 seconds
   - **Expected**: Countdown reaches 0
   - **Expected**: Automatically navigates back to Alarm Ringing page (FR-029)
   - **Expected**: Alarm sound resumes playing (FR-030)
4. Observe Alarm Ringing page
   - **Expected**: "Start Mission" button still available (FR-031)
   - **Expected**: User can retry mission
5. Tap "Start Mission" again
   - **Expected**: Mission execution restarts with fresh 30-second timer
   - **Expected**: Previous timeout does not affect retry

**Acceptance Criteria**:
- ✓ Idle timer expires after 30 seconds (FR-029)
- ✓ Auto-navigate to alarm ringing (FR-029)
- ✓ Alarm resumes ringing (FR-030)
- ✓ User can retry mission (FR-031)

---

## Scenario 5: Force-Close During Mission Execution

**Goal**: Verify idle timer continues running when app force-closed (FR-022, FR-023)

**Prerequisites**: Create an alarm with mission, set for 1 minute from now

**Steps**:
1. Wait for alarm to trigger
2. Tap "Start Mission" button
   - **Expected**: Alarm pauses, mission execution begins
3. Wait 5 seconds (timer at 25 seconds remaining)
4. Force-close the app (swipe up from recent apps on Android / swipe up on iOS)
   - **Expected**: App terminates
5. Wait 30 seconds (total: 5s in-app + 30s force-closed = timer should expire)
6. Reopen the app
   - **Expected**: Alarm Ringing page appears automatically (FR-023)
   - **Expected**: Alarm sound playing (timer expired during force-close)
   - **Expected**: "Start Mission" button available for retry

**Acceptance Criteria**:
- ✓ Idle countdown continues during force-close (FR-022)
- ✓ Alarm Ringing page shows when timer expires (FR-023)
- ✓ Mission progress persisted and recovered

**Alternative Scenario** (timer not expired):
1. Force-close app after 5 seconds
2. Reopen app after 10 seconds (15 total, timer still active)
   - **Expected**: Mission Execution page resumes
   - **Expected**: Countdown shows ~15 seconds remaining
   - **Expected**: User can continue mission

---

## Scenario 6: Storage Full During Photo Capture

**Goal**: Verify graceful handling when device storage is full (FR-042)

**Prerequisites**: Simulate full storage (or test on device with <10MB free space)

**Steps**:
1. Trigger alarm with mission, start mission execution
2. Take a photo when storage is full
   - **Expected**: Photo capture fails (device error)
   - **Expected**: Mission still accepts as success (FR-042)
   - **Expected**: Navigate to Success page
3. Observe Success page
   - **Expected**: Success message displayed
   - **Expected**: Warning SnackBar appears: "Storage full - photo not saved"
4. Tap "Done"
   - **Expected**: Alarm dismissed, returns to home

**Acceptance Criteria**:
- ✓ Storage failure does not block alarm dismissal (FR-042)
- ✓ User informed via warning message (FR-042)
- ✓ Mission treated as success

---

## Scenario 7: Alarm Without Mission (Baseline)

**Goal**: Verify alarms without missions still work normally

**Prerequisites**: Create alarm WITHOUT mission assigned

**Steps**:
1. Wait for alarm to trigger
   - **Expected**: Alarm Ringing page appears
   - **Expected**: "Cancel Alarm" button visible (NOT "Start Mission") (FR-019)
2. Tap "Cancel Alarm" button
   - **Expected**: Alarm stops immediately (FR-020)
   - **Expected**: Returns to home screen
   - **Expected**: No mission execution

**Acceptance Criteria**:
- ✓ Alarms without missions unchanged (FR-019, FR-020)
- ✓ "Cancel Alarm" button dismisses alarm without mission

---

## Scenario 8: Mission Selection Grid Layout (UI Validation)

**Goal**: Verify mission cards match reference screenshot design

**Steps**:
1. Navigate to Mission Selection page
2. Observe grid layout
   - **Expected**: 2-column grid (per user requirements)
   - **Expected**: Mission cards have:
     - Icon at top (camera icon for photo mission)
     - Mission name below icon
     - Short description below name
   - **Expected**: Card background color: AppColors.surfaceA20 (#282828)
   - **Expected**: Icon color: AppColors.primaryA10 (#77DAC8)
   - **Expected**: Text colors:
     - Name: Colors.white
     - Description: AppColors.surfaceA60 (#8B8B8B)
3. Tap a card
   - **Expected**: Card highlights/elevates on tap
   - **Expected**: Bottom sheet appears smoothly

**Acceptance Criteria**:
- ✓ Grid layout matches reference screenshot
- ✓ All colors use theme (no hardcoded values)
- ✓ Icon, name, description visible on each card (FR-002)
- ✓ Cards responsive to touch

---

## Scenario 9: Mission Progress Bar Visibility

**Goal**: Verify progress bar displays during mission execution (FR-026)

**Steps**:
1. Start mission execution (via alarm or "Try Out")
2. Observe top of screen
   - **Expected**: Linear progress bar visible at very top edge
   - **Expected**: Progress bar color: AppColors.primaryA10
   - **Expected**: Track color: AppColors.surfaceA40
3. Watch countdown
   - **Expected**: Progress bar animates smoothly from 100% (30s) to 0% (0s)
4. Interact with camera
   - **Expected**: Progress bar resets to 100% (30s)

**Acceptance Criteria**:
- ✓ Progress bar visible at top edge (FR-026)
- ✓ Countdown animation smooth
- ✓ Resets on interaction (FR-028)

---

## Scenario 10: Re-check Constitutional Compliance

**Goal**: Verify implementation follows constitution principles

**Manual Checks**:
1. **Feature-First Architecture (Principle I)**:
   - ✓ All mission code in `lib/features/missions/` directory
   - ✓ Models, services, screens, providers isolated
   - ✓ Only alarm model extended (minimal cross-feature dependency)

2. **Mission-Based Control Flow (Principle II)**:
   - ✓ Alarm pauses on "Start Mission" (FR-024)
   - ✓ 30-second inactivity detection works (FR-027-FR-030)
   - ✓ Mission completion required to dismiss alarm (FR-032)

3. **Platform-Native Integration (Principle IV)**:
   - ✓ Camera permission requested (FR-035)
   - ✓ Permission denial handled (FR-036)

4. **MVP Simplicity (Principle V)**:
   - ✓ Photo validation stubbed (any photo = success, FR-039)
   - ✓ Only 1 mission type (FR-003)
   - ✓ No AI validation implemented

5. **UI Theming**:
   - ✓ All colors from `lib/app/theme/dark_theme.dart`
   - ✓ No hardcoded color values in mission widgets
   - ✓ Shared widgets reused (from `lib/shared/widgets/`)

**Acceptance Criteria**:
- ✓ All constitutional principles followed
- ✓ No hardcoded colors found in mission code
- ✓ Mission feature independently testable (isolated structure)

---

## Performance Validation (Manual)

**Goal**: Verify performance constraints met

**Metrics to Observe**:
1. **UI Smoothness**: 60 fps during mission execution
   - Test: Scroll through mission selection grid, no jank
2. **Alarm Trigger Latency**: <100ms from scheduled time to ringing page
   - Test: Set alarm for exact minute, measure delay
3. **Mission Interaction Response**: <50ms from camera tap to timer reset
   - Test: Rapid camera captures, observe countdown reset immediately

**Acceptance Criteria**:
- ✓ UI smooth (no dropped frames)
- ✓ Alarm triggers within 100ms of schedule
- ✓ Mission interactions respond quickly (<50ms)

---

## Regression Checks

**Existing Features to Verify Unchanged**:
1. Alarms without missions still work (Scenario 7)
2. Alarm list page still displays correctly
3. Create/Edit Alarm page unchanged (except new "Add Mission" section)
4. Alarm scheduling reliability unchanged

---

## Known Limitations (Phase 1)

**Not Tested** (out of scope):
- AI-based mirror detection (FR-040 deferred)
- Voice mission type (future phase)
- Shake mission type (future phase)
- Multiple missions per alarm (FR-011 limits to 1)
- Mission retake in execution (FR-041 retake before submission only)

---

## Next Steps

After all quickstart scenarios pass:
1. Run `/tasks` command to generate implementation task list
2. Begin implementation following task order
3. Re-run quickstart scenarios after implementation to validate
