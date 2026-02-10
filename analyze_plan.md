# Alarm Feature Edge Case Analysis Plan

## Overview
This document analyzes edge cases in the alarm feature flow, comparing expected behavior vs current implementation.

---

## 1. Normal Flow (Baseline)

### 1.1 Create Alarm → Alarm Rings → Complete Missions → Done

| Step | Expected Behavior | Current Behavior | Status |
|------|------------------|------------------|--------|
| User creates alarm | Alarm saved, scheduled with native AlarmManager | ✅ Implemented | |
| Alarm fires at scheduled time | Native service plays sound, shows notification | ✅ Implemented | |
| User opens alarm ringing screen | Shows time, missions, snooze button | ✅ Implemented | |
| User taps "Start Mission" | Pauses alarm, starts first mission | ✅ Implemented | |
| User completes mission | Shows success overlay, moves to next mission | ✅ Implemented | |
| User completes all missions | Shows success screen, dismisses alarm | ✅ Implemented | |
| User returns to alarms page | Alarm shows as not in progress, next trigger updated | ⚠️ Badge may persist (snooze count not reset after mission success) | 🔴 BUG |

---

## 2. App Lifecycle Edge Cases

### 2.1 User Force-Closes App During Mission Execution

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Alarm state | Mission timeout scheduled (30s), alarm config saved | ⚠️ Only selfie screen saves config; shake/shape do NOT | 🔴 BUG |
| When timeout fires | Native resumes alarm with correct sound/vibration settings | ⚠️ Uses default values for shake/shape missions | 🔴 BUG |
| User reopens app | Should show alarm ringing screen | ✅ `checkTimeoutOnResume()` navigates to `/alarm-ringing` | ✅ WORKS |
| Mission progress | Missions reset to beginning (start from mission 1) | ✅ Alarm ringing screen shows all missions | ✅ EXPECTED |

**BUG DETAILS:**
- `selfie_execution_screen.dart:145-169` saves full alarm config (title, sound, vibration, extraLoud)
- `shake_execution_screen.dart` - does NOT save alarm config
- `shape_execution_screen.dart` - does NOT save alarm config
- **Fix:** Move config saving to `MissionExecutionMixin.saveAlarmConfigForTimeout()`

### 2.2 User Force-Closes App During Snooze Period

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Alarm state | Alarm rescheduled with native AlarmManager at snooze time | ✅ `NativeAlarmService.scheduleAlarm()` called in `_snooze()` (line 220-229) | ✅ WORKS |
| When snooze time arrives | Native alarm fires again | ✅ AlarmReceiver triggers, opens alarm ringing screen | ✅ WORKS |
| User reopens app before snooze ends | Shows alarms list, alarm marked "in progress" | ✅ `isPendingSnooze` check shows badge (snoozeCount > 0 && nextTriggerAtLocal is future) | ✅ WORKS |

### 2.3 User Tries to Modify/Delete Alarm While In Progress

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Edit alarm during snooze | Block with message | ✅ Shows dialog "Alarm In Progress" (create_edit:180-220) | ✅ WORKS |
| Delete alarm during snooze | Block with message | ✅ Shows snackbar "Cannot delete alarm while it is in progress" | ✅ WORKS |
| Toggle alarm off during snooze | Block with message | ✅ Shows dialog "Alarm In Progress" (alarms_page:106-116) | ✅ WORKS |
| Edit alarm during mission | Block with message | ✅ `isMissionActive` check in `_isAlarmInProgressNow` | ✅ WORKS |
| Delete alarm during mission | Block with message | ✅ `isMissionActive` check in `_isAlarmInProgress` | ✅ WORKS |

**Implementation:** `_isAlarmInProgressNow()` checks 3 conditions:
1. `isActive` - alarm currently ringing (native foreground service active)
2. `isMissionActive` - mission being executed (native mission flag set)
3. `isPendingSnooze` - alarm snoozed (`currentSnoozeCount > 0` AND `nextTriggerAtLocal` is in future)

---

## 3. Multiple Alarms Edge Cases

### 3.1 Another Alarm Fires While User is Doing Mission

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Second alarm triggers | Queued - waits until current alarm dismissed | ✅ Delays 5 min, retries up to 2x (AlarmReceiver.kt:56-77) | ✅ IMPLEMENTED |
| After 10 min (2 retries) | Shows "Missed alarm" notification, alarm skipped | ✅ Shows "Missed alarm" notification, alarm skipped | ✅ EXPECTED |
| Mission continuation | Current mission continues uninterrupted | ✅ Mission continues (missionConflict check) | ✅ IMPLEMENTED |

### 3.2 Another Alarm Fires During Snooze Period

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Second alarm (B) triggers during snooze | Alarm B rings immediately (A is not "active") | ✅ `isAlarmActive()` = false during snooze, B rings | ✅ CORRECT |
| Snoozed alarm (A) resumes, user finished B | Alarm A rings normally | ✅ No mission conflict, A rings | ✅ CORRECT |
| Snoozed alarm (A) resumes, user doing B mission | Alarm A is queued (B mission active) | ✅ `missionConflict` triggers delay | ✅ CORRECT |

---

## 4. Mission-Specific Edge Cases

### 4.1 Mission Timeout (30 seconds inactivity)

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Timer reaches 30s | Returns to alarm ringing screen | ✅ Native `MissionTimeoutReceiver` fires, resumes alarm and navigates to `/alarm-ringing` | ✅ WORKS |
| Partial progress | Progress lost, restart from mission 1 | ✅ Alarm ringing screen shows all missions again (expected behavior) | ✅ EXPECTED |

### 4.2 Camera Permission Denied During Selfie Mission

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Permission denied | ? | ? | ⏳ TO ANALYZE |
| User can't complete mission | ? | ? | ⏳ TO ANALYZE |

### 4.3 User Skips Mission (After 8 Failed Attempts)

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Skip trigger | ? | Moves to next mission or success screen | ⏳ TO VERIFY |
| All missions skipped | ? | ? | ⏳ TO ANALYZE |

---

## 5. Snooze Edge Cases

### 5.1 Max Snooze Count Reached

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| At max count | Snooze button hidden | ✅ `canSnooze = (maxCount - currentSnoozeCount) > 0` (line 437-439) | ✅ WORKS |
| User attempts snooze | Should not allow | ✅ Button hidden + `_snooze()` returns early if remainingSnoozes <= 0 (line 165) | ✅ WORKS |

### 5.2 Snooze State Persistence Across App Restart

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| App killed during snooze | `currentSnoozeCount` persisted | ✅ Alarm model saved via `incrementSnoozeCount()` which calls `upsert()` | ✅ WORKS |
| App reopens | Shows correct remaining snoozes | ✅ Alarm loaded from Hive with persisted `currentSnoozeCount` | ✅ WORKS |

---

## 6. Navigation Edge Cases

### 6.1 User Navigates Away From Alarm Ringing Screen

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| User presses back | Prevented | ✅ `PopScope(canPop: false)` at line 441-442 | ✅ WORKS |
| User swipes to close app | Alarm continues ringing | ✅ Native foreground service keeps running | ✅ WORKS |
| User opens another app | Alarm continues ringing | ✅ Native foreground service keeps running | ✅ WORKS |

### 6.2 User Navigates Away From Mission Screen

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| User presses back | Prevented during mission | ✅ All screens have `PopScope(canPop: widget.previewMode)` | ✅ WORKS |
| User goes to home screen | 30s timeout triggers alarm resume | ✅ Native `MissionTimeoutReceiver` resumes alarm after 30s | ✅ WORKS |

---

## 7. Data Consistency Edge Cases

### 7.1 Alarm Completion State Reset

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| Snooze count reset | Reset `currentSnoozeCount` to 0 | ⚠️ `resetSnoozeCount()` is NEVER called | 🔴 BUG |
| Recurring alarm (weekly) | Reschedule for next occurrence automatically | ⚠️ NOT rescheduled - stale nextTriggerAtLocal | 🔴 BUG |
| One-time alarm | Stay enabled, ring again next day at same time | ⚠️ Need to verify behavior | ⏳ TO VERIFY |

**BUG DETAILS:**
- `mission_success_screen.dart:_dismissAlarm()` only stops native service
- Does NOT call `alarmsProvider.resetSnoozeCount(alarmId)`
- Does NOT call `upsert()` to recalculate `nextTriggerAtLocal` for recurring alarms
- **Fix:** On mission success, call provider to:
  1. Reset snooze count to 0
  2. Recalculate nextTriggerAtLocal (calls `upsert` which reschedules)
  3. Reschedule native alarm for next occurrence

### 7.2 In-Progress Badge on Alarms Page

| Aspect | Expected Behavior | Current Behavior | Status |
|--------|------------------|------------------|--------|
| During active ringing | Shows "In Progress" badge | ✅ `isActive` check (alarm.id.hashCode == activeId) | ✅ WORKS |
| During mission | Shows "In Progress" badge | ✅ `isMissionActive` check (alarm.id.hashCode == activeMissionId) | ✅ WORKS |
| During snooze | Shows "In Progress" badge | ✅ `isPendingSnooze` check (currentSnoozeCount > 0 && nextTriggerAtLocal is future) | ✅ WORKS |
| After completion | Badge removed | ⚠️ Depends on snooze count reset (see bug 7.1) | 🟡 PARTIAL |

**Note:** Badge removal after completion depends on `currentSnoozeCount` being reset to 0. Currently this only works for "Dismiss without missions" flow, NOT for mission success flow.

---

## 8. Summary of Findings

### 🔴 Bugs Found (3) - ALL FIXED

#### BUG 1: Shake/Shape missions don't save alarm config for timeout ✅ FIXED
- **Location:** `shake_execution_screen.dart`, `shape_execution_screen.dart`
- **Impact:** When user force-closes app during shake/shape mission, timeout resumes alarm with default settings instead of original alarm settings
- **Fix:** Created `AlarmConfigSaver` utility and added config saving to shake/shape screens

#### BUG 2: Snooze count not reset after mission success ✅ FIXED
- **Location:** `mission_success_screen.dart:_dismissAlarm()`
- **Impact:** After completing missions, `currentSnoozeCount` remains > 0, causing:
  - "In Progress" badge persists on alarms page
  - Next alarm ring may have incorrect remaining snoozes
- **Fix:** Added `ref.read(alarmsProvider.notifier).resetSnoozeCount(alarmId)` call

#### BUG 3: Recurring alarms not rescheduled after mission success ✅ FIXED
- **Location:** `mission_success_screen.dart:_dismissAlarm()`
- **Impact:** Weekly recurring alarms don't schedule for next occurrence after completion
- **Fix:** `resetSnoozeCount()` now calls `upsert()` which recalculates `nextTriggerAtLocal` and reschedules

### 🟡 Minor Issues (1) - ALREADY IMPLEMENTED

#### ISSUE 1: Back button not prevented on mission screens ✅ ALREADY DONE
- **Location:** Mission execution screens (selfie, shake, shape)
- **Status:** All screens already have `PopScope(canPop: widget.previewMode)` - back is blocked during actual mission

### ✅ Working Correctly (13 items verified)

1. Alarm creation and scheduling
2. Alarm ringing with sound/vibration
3. Snooze button visibility based on remaining count
4. Snooze scheduling and persistence
5. In-progress blocking for edit/delete/toggle
6. Multiple alarm queuing during mission
7. Multiple alarm handling during snooze
8. Mission timeout and alarm resume
9. PopScope on alarm ringing screen
10. Native foreground service persistence
11. In-progress badge display conditions
12. Snooze state persistence across app restart
13. Dismiss without missions (resets snooze correctly)

---

## Recommended Fix Priority

1. **HIGH:** BUG 2 & 3 - Mission success not properly completing alarm (affects user experience every time)
2. **MEDIUM:** BUG 1 - Alarm config not saved for shake/shape timeout (edge case but causes wrong alarm behavior)
3. **LOW:** ISSUE 1 - Back button on mission screens (timeout handles this gracefully)

---

## Code Analysis Notes

### Key Files Analyzed
- `alarm_ringing_screen.dart` - Snooze handling, dismiss logic, PopScope
- `mission_success_screen.dart` - Mission completion handling (bugs found here)
- `mission_execution_mixin.dart` - Timeout scheduling, config saving
- `alarms_page.dart` - In-progress detection, delete protection
- `alarm_card.dart` - Badge display
- `alarms_provider.dart` - `resetSnoozeCount()` method exists but unused

### Comparison: Dismiss Without Missions vs Mission Success
| Flow | Resets Snooze | Calls upsert | Reschedules |
|------|--------------|--------------|-------------|
| `_dismissAlarmWithoutMissions()` | ✅ Yes (line 252) | ✅ Yes (line 254) | ✅ Yes |
| `MissionSuccessScreen._dismissAlarm()` | ❌ No | ❌ No | ❌ No |

This inconsistency is the root cause of bugs 2 and 3.

