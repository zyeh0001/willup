# Quickstart: Alarm Permission Setup Validation

**Feature**: 004-alarm-small-fixes
**Date**: 2025-10-20
**Purpose**: Integration test scenarios for validating alarm time picker and permission setup functionality

---

## Scenario 1: Time Picker Infinite Scroll (New Alarm Creation)

**Validates**: FR-001, FR-002, FR-004

**Setup**:
- Fresh app install or existing installation
- No existing alarms created (or ignore existing)
- Test on both iOS and Android

**Prerequisites**:
- Device running iOS 15+ or Android with API level 21+
- App installed and opened

**Test Steps**:

1. Navigate to Alarms tab
2. Tap "Create Alarm" button (bottom-right + icon)
3. Observe time picker modal with default time 8:00 AM
4. **Test hour wheel backward scroll**:
   - Scroll hour wheel down (backward in time): 8 → 7 → 6 → 5 → 4 → 3 → 2 → 1 → 12 → 11 → 10...
   - Verify scroll continues infinitely without stopping
5. **Test hour wheel forward scroll**:
   - Scroll hour wheel up (forward in time): 8 → 9 → 10 → 11 → 12 → 1 → 2 → 3...
   - Verify scroll continues infinitely without stopping
6. **Test minute wheel bidirectional scroll**:
   - Scroll minute wheel down: 00 → 59 → 58 → 57...
   - Scroll minute wheel up: 00 → 01 → 02 → 03...
   - Verify both directions scroll infinitely
7. **Test AM/PM toggle**:
   - Scroll hour from 11 AM → 12 PM (observe AM changes to PM)
   - Scroll from 12 PM → 1 PM (PM persists)
   - Scroll from 12 AM → 11 PM (observe transition)

**Expected Results**:
- ✅ Hour wheel scrolls infinitely in both directions
- ✅ Minute wheel scrolls infinitely in both directions
- ✅ Selected time updates correctly in UI preview
- ✅ AM/PM indicator toggles correctly when crossing 12-hour boundary
- ✅ No scroll range limitations
- ✅ Smooth scroll animation (60 fps)

**Failure Indicators**:
- ❌ Scroll stops at certain hour/minute values
- ❌ Scroll only works in one direction
- ❌ AM/PM doesn't toggle correctly
- ❌ Time preview doesn't update
- ❌ Jerky or laggy scroll animation

**Regression Check**:
- Edit an existing alarm and verify time picker still works correctly (should be unchanged)

---

## Scenario 2: Permission Setup on First Alarms Page Access

**Validates**: FR-005, FR-006, FR-007, FR-008, FR-009, FR-010, FR-011

**Setup**:
- Fresh app install (or clear app data to simulate fresh install)
- No alarm permissions granted
- Test on Android device (permissions most relevant on Android)

**Prerequisites**:
- Device running Android 12+ (API 31+) for full permission testing
- App installed, never opened before (or app data cleared)

**Test Steps**:

1. Open WillUp app for the first time
2. Navigate to Alarms tab
3. **Verify permission setup screen appears**:
   - Screen title: "Setup Alarm Permissions" or similar
   - Close/skip button visible in top-right
4. **Verify permission steps display**:
   - At least 4 permission steps shown (notification, exact alarm, camera, microphone)
   - Each step shows:
     - Icon indicating status (unchecked radio button for pending)
     - Title (e.g., "Notifications")
     - Description explaining why permission is needed
     - "Grant" button (or settings navigation button)
5. **Grant notification permission**:
   - Tap "Grant" button for notification permission
   - System permission dialog appears
   - Tap "Allow" in system dialog
   - App returns to permission setup screen
6. **Verify permission marked as granted**:
   - Notification permission step shows:
     - Checkmark icon (✓)
     - Green check badge or similar visual indicator
     - "Grant" button disabled or hidden
7. **Test exact alarm permission (Android 12+)**:
   - Tap "Grant" for exact alarm permission
   - App navigates to system settings screen (not standard permission dialog)
   - Toggle "Allow setting alarms and reminders" in settings
   - Return to app (back button or app switcher)
   - Permission setup screen shows exact alarm as granted
8. **Grant camera permission**:
   - Tap "Grant" for camera
   - System dialog appears
   - Allow camera access
   - Verify checkmark appears
9. **Skip remaining permissions**:
   - Tap "Skip" or close button at top-right
   - Permission wizard dismisses
   - Alarms page appears (empty alarms list)

**Expected Results**:
- ✅ Permission setup screen shows before alarms list on first access
- ✅ Each permission step clearly explains its purpose
- ✅ Granted permissions show checkmark and cannot be re-requested
- ✅ Different permission types (runtime vs special settings) handled correctly
- ✅ Skip button allows bypassing wizard (alarms list appears afterward)
- ✅ UI updates reactively when permissions granted

**Failure Indicators**:
- ❌ Permission screen doesn't appear
- ❌ Permission descriptions missing or unclear
- ❌ Granted permissions don't show checkmark
- ❌ Can't skip the wizard
- ❌ App crashes when requesting permissions

---

## Scenario 3: Permission Prompt on Alarm Creation After Skip

**Validates**: FR-012, FR-013, FR-014

**Setup**:
- User previously skipped permission setup wizard
- Some or all alarm permissions not granted
- Alarms list is visible (bypassed wizard)

**Prerequisites**:
- Completed Scenario 2 steps 1-9 (skipped wizard)
- OR manually skip permission wizard

**Test Steps**:

1. On alarms list page, tap "Create Alarm" button
2. **Verify permission prompt appears**:
   - Permission wizard or dialog appears
   - Shows missing permissions only (not already-granted ones)
3. **Test denial and re-prompt**:
   - Deny notification permission (tap "Deny" in system dialog)
   - Permission prompt appears again
   - Deny again
   - Permission prompt appears again
4. **Grant notification permission**:
   - On third attempt, tap "Allow"
   - Permission wizard updates, moves to next missing permission
5. **Grant exact alarm permission**:
   - Navigate to settings
   - Enable exact alarms
   - Return to app
   - Permission wizard detects grant
6. **Grant camera permission**:
   - Tap "Grant"
   - Allow camera access
7. **Grant microphone permission**:
   - Tap "Grant"
   - Allow microphone access
8. **Verify alarm creation proceeds**:
   - All permissions granted
   - Permission wizard dismisses
   - Create alarm screen appears
9. **Test exit flow**:
   - Return to alarms list without creating alarm
   - Tap "Create Alarm" again
   - Deny a permission
   - Use back button or swipe to exit wizard
   - Verify return to alarms list (alarm creation canceled)

**Expected Results**:
- ✅ Cannot create alarm without granting permissions
- ✅ Denied permissions re-prompt (not infinite loop, allows retry)
- ✅ After all permissions granted, alarm creation screen appears
- ✅ User can exit flow at any time to cancel alarm creation
- ✅ Permission state persists (don't lose granted permissions)

**Failure Indicators**:
- ❌ Can create alarm without permissions
- ❌ Denied permission blocks forever (no retry)
- ❌ Infinite permission denial loop
- ❌ Can't exit permission flow
- ❌ Crash when denying permissions

---

## Scenario 4: Permission Revocation Detection

**Validates**: FR-017, FR-018

**Setup**:
- User previously granted all alarm permissions
- Alarms can be accessed without permission wizard
- At least one alarm exists (optional)

**Prerequisites**:
- All alarm permissions granted (completed Scenario 2 or 3)
- App in background or closed

**Test Steps**:

1. **Verify baseline state**:
   - Navigate to Alarms tab
   - Alarms page appears immediately (no permission wizard)
2. **Revoke camera permission externally**:
   - Put app in background (home button)
   - Open device Settings > Apps > WillUp > Permissions
   - Find "Camera" permission
   - Toggle off / revoke camera permission
   - Leave other permissions granted
3. **Return to app and navigate to alarms**:
   - Open WillUp app again
   - Navigate to Alarms tab (or reopen if already on that tab)
4. **Verify permission setup screen reappears**:
   - Permission wizard shows
   - Camera permission displays as not granted (unchecked)
   - Other permissions still show as granted (checkmarks)
   - Cannot access alarms list until camera permission re-granted
5. **Re-grant camera permission**:
   - Tap "Grant" for camera
   - Allow camera access in system dialog
   - Permission wizard detects grant
6. **Verify alarms list accessible again**:
   - All permissions granted
   - Permission wizard dismisses or shows "Done" button
   - Alarms page appears
   - Existing alarms still present (if any)

**Additional Test (Revoke Multiple Permissions)**:
1. Revoke notification AND microphone permissions externally
2. Navigate to alarms
3. Verify both show as not granted
4. Re-grant both
5. Verify access restored

**Expected Results**:
- ✅ Permission setup screen appears when permission revoked
- ✅ Revoked permission shows as not granted (no checkmark)
- ✅ Already-granted permissions still show as granted
- ✅ Must re-grant revoked permission before accessing alarms list
- ✅ Existing alarm data preserved (revocation doesn't delete alarms)

**Failure Indicators**:
- ❌ Can access alarms list with revoked permissions
- ❌ Permission wizard doesn't detect revocation
- ❌ All permissions show as not granted (false negative)
- ❌ App crashes when permissions revoked
- ❌ Existing alarms deleted

---

## Scenario 5: Permission Wizard Lifecycle Handling

**Validates**: FR-015, FR-016 (app resume detection)

**Setup**:
- Permission wizard is open
- At least one permission not yet granted

**Prerequisites**:
- Completed Scenario 2 steps 1-4 (wizard open)

**Test Steps**:

1. **Navigate to settings without granting**:
   - Permission wizard showing
   - Tap "Grant" for notification permission
   - System dialog appears
   - Tap "Deny"
   - Observe wizard still showing
2. **Open settings manually**:
   - Tap "Grant" again
   - System dialog appears
   - Instead of granting, press home button
   - Open device Settings > Apps > WillUp > Permissions
   - Grant notification permission in settings
   - Return to app via app switcher
3. **Verify permission wizard detects grant on resume**:
   - App resumes
   - Permission wizard updates automatically
   - Notification permission shows as granted (checkmark)
   - No manual refresh needed
4. **Test incomplete settings visit**:
   - Tap "Grant" for camera permission
   - System dialog appears or settings opens
   - Navigate away WITHOUT granting (home button)
   - Go to settings but don't change permission
   - Return to app
   - Verify camera still shows as not granted
   - Wizard displays incomplete status correctly

**Expected Results**:
- ✅ Permission wizard detects grants when app resumes from settings
- ✅ UI updates automatically (no manual refresh button needed)
- ✅ Wizard shows incomplete status if permission not granted
- ✅ No false positives (doesn't show granted if not actually granted)

**Failure Indicators**:
- ❌ Wizard doesn't detect permission changes on resume
- ❌ Must manually refresh or restart app
- ❌ False positive (shows granted when not)
- ❌ App crashes on resume

---

## Scenario 6: Consistent UI Across Modes and Alarms

**Validates**: FR-019 (follow modes permission pattern)

**Setup**:
- Access both modes and alarms permission wizards
- Compare visual design and UX flow

**Prerequisites**:
- Modes permission wizard exists (reference implementation)
- Alarms permission wizard implemented

**Test Steps**:

1. **Open modes permission wizard**:
   - Navigate to Modes tab
   - Observe permission wizard if shown (or trigger it)
   - Note visual design: colors, fonts, spacing, icons
2. **Open alarms permission wizard**:
   - Navigate to Alarms tab
   - Observe permission wizard
3. **Compare UI elements**:
   - Permission step cards/list items: same layout?
   - Icon styles: same check/radio button icons?
   - Typography: same font sizes and weights?
   - Spacing: same padding and margins?
   - Colors: same theme colors?
   - Buttons: same "Grant" button style?
4. **Compare UX flow**:
   - Both show steps sequentially?
   - Both highlight current step?
   - Both allow skipping?
   - Both detect app resume?

**Expected Results**:
- ✅ Alarms permission wizard matches modes permission wizard visually
- ✅ Same UI components and styling used
- ✅ Same interaction patterns (grant, skip, refresh on resume)
- ✅ Consistent user experience

**Failure Indicators**:
- ❌ Different visual design
- ❌ Different UX flow
- ❌ Inconsistent styling

---

## Performance Validation

**Validates**: Technical Context performance goal (60 fps UI, <100ms permission check latency)

**Setup**:
- Test on mid-range Android device (e.g., Pixel 4a, Samsung Galaxy A52)

**Test Steps**:

1. **Measure permission check latency**:
   - Navigate to Alarms tab from another tab
   - Observe delay before permission wizard appears
   - Should be instant (<100ms perceived)
2. **Measure time picker scroll performance**:
   - Open time picker modal
   - Rapidly scroll hour/minute wheels
   - Observe for frame drops or jank
3. **Measure permission wizard scroll performance**:
   - Open permission wizard with 4+ steps
   - Scroll the step list up and down
   - Observe smoothness

**Expected Results**:
- ✅ Permission check completes in <100ms
- ✅ Time picker scroll maintains 60 fps
- ✅ Permission wizard scroll maintains 60 fps
- ✅ No visible lag or frame drops

**Failure Indicators**:
- ❌ Noticeable delay before permission check
- ❌ Stuttering or frame drops during scroll
- ❌ Unresponsive UI

---

## Test Environment

**Recommended Devices**:
- **Android**: Google Pixel 7 (Android 13+) or Samsung Galaxy A52 (Android 12+)
- **iOS**: iPhone 12 (iOS 15+) or iPhone 14 (iOS 16+)

**Test Data Reset**:
```bash
# Android: Clear app data
adb shell pm clear com.example.willup

# iOS: Uninstall and reinstall app
```

**Permission Reset** (Android):
```bash
# Revoke all permissions
adb shell pm revoke com.example.willup android.permission.POST_NOTIFICATIONS
adb shell pm revoke com.example.willup android.permission.CAMERA
adb shell pm revoke com.example.willup android.permission.RECORD_AUDIO
```

---

## Success Criteria Summary

| Scenario | Pass Criteria |
|----------|---------------|
| 1. Time Picker Infinite Scroll | Hour and minute wheels scroll infinitely in both directions |
| 2. Permission Setup First Access | Wizard shows, permissions grant successfully, skip works |
| 3. Permission Prompt After Skip | Cannot create alarm without permissions, re-prompt on deny, can exit flow |
| 4. Permission Revocation Detection | Wizard reappears when permission revoked, shows correct status |
| 5. Permission Wizard Lifecycle | Detects permission changes on app resume without manual refresh |
| 6. UI Consistency | Alarms wizard matches modes wizard design and UX |
| Performance | <100ms permission check, 60 fps scroll on mid-range devices |

---

**Status**: ✅ Ready for implementation and testing

**Next Step**: Generate tasks.md from this quickstart and contracts (/tasks command)
