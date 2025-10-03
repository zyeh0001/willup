# Alarm System Logic - WillUp

## Main Issue & Root Cause

**Problem:** Alarm ringing screen was not appearing when app was in background or killed - only notification showed.

**Root Cause:**
Starting from Android 10+, there are strict **background activity launch restrictions**. Apps cannot launch activities from background contexts (like BroadcastReceivers) without special permissions. Full-screen intent notifications require `USE_FULL_SCREEN_INTENT` permission on Android 12+ and are still unreliable.

**Solution:**
**Foreground Services have an exemption** - they CAN launch activities even when the app is in background. By launching the activity directly from `AlarmForegroundService.startAlarm()`, we bypass the background restrictions completely.

---

## Complete Alarm Flow

### Overview
The alarm system uses a combination of Android native components and Flutter UI to ensure reliable alarm triggering across all app states (foreground, background, killed).

### Architecture Components

#### Native Android Components
1. **AlarmManager** - System service for scheduling exact-time alarms
2. **AlarmReceiver** (BroadcastReceiver) - Receives alarm triggers
3. **AlarmForegroundService** (ForegroundService) - Plays audio, vibrates, and launches UI
4. **MainActivity** (FlutterActivity) - Main Flutter activity with alarm routing

#### Flutter Components
1. **NativeAlarmService** - Dart interface to native alarm methods
2. **AlarmRingingScreen** - Full-screen alarm UI
3. **MissionsScreen** - Mission completion UI
4. **AppRouter** (go_router) - Navigation between screens

---

## Detailed Flow Breakdown

### 1. Scheduling an Alarm

**Trigger:** User sets an alarm in the Flutter UI

```
Flutter (AlarmSchedulerService)
  “ MethodChannel call: 'scheduleAlarm'
MainActivity.scheduleAlarm()
  “ AlarmManager.setExactAndAllowWhileIdle()
System AlarmManager
  “ Stores alarm with timestamp
PendingIntent ’ AlarmReceiver
```

**Key Classes:**
- **lib/core/services/native_alarm_service.dart:22** - `scheduleAlarm()` method
- **android/app/src/main/kotlin/com/example/willup/MainActivity.kt:182** - `scheduleAlarm()` implementation
- Uses `AlarmManager.RTC_WAKEUP` to wake device from sleep
- Uses `setExactAndAllowWhileIdle()` for precise timing even in Doze mode

---

### 2. Alarm Triggers (The Critical Path)

**When:** Scheduled time is reached

```
System AlarmManager fires
  “
AlarmReceiver.onReceive()
  “ (Step 1) Start Foreground Service
  |   Intent ’ AlarmForegroundService
  |   Pass: alarm_id, title, body
  “ (Step 2) Post Full-Screen Notification (backup)
  |   NotificationManager.notify()
  |   Category: CATEGORY_ALARM
  |   Priority: PRIORITY_MAX
  “
AlarmForegroundService.onStartCommand()
  “
AlarmForegroundService.startAlarm()
  “ (Step 1) Start as Foreground Service
  |   startForeground(NOTIFICATION_ID, notification)
  “ (Step 2) = LAUNCH ACTIVITY FROM SERVICE
  |   startActivity(MainActivity with route="/alarm-ringing")
  |    This works even from background!
  “ (Step 3) Start Audio Playback
  |   MediaPlayer with USAGE_ALARM
  |   Looping, fade-in volume (0.1 ’ 1.0 over 30s)
  “ (Step 4) Start Vibration
      Vibrator with repeating pattern
```

**Key Classes:**
- **android/app/src/main/kotlin/com/example/willup/AlarmReceiver.kt:17** - Entry point when alarm fires
- **android/app/src/main/kotlin/com/example/willup/AlarmForegroundService.kt:68** - `startAlarm()` orchestrator
- **android/app/src/main/kotlin/com/example/willup/AlarmForegroundService.kt:91** - `launchAlarmActivity()` - **CRITICAL FIX**

---

### 3. Activity Launch & Screen Display

**Scenario A: App is KILLED or BACKGROUND**

```
AlarmForegroundService.launchAlarmActivity()
  “ startActivity(MainActivity)
  |   Intent extras: route="/alarm-ringing", alarm_id=X
  |   Flags: FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP | FLAG_ACTIVITY_SINGLE_TOP
  “
MainActivity.onCreate()
  “ Detect route="/alarm-ringing"
  |   isAlarmRinging = true
  “ Show over lockscreen
  |   setShowWhenLocked(true)
  |   setTurnScreenOn(true)
  |   requestDismissKeyguard()
  “
Flutter Engine Starts
  “
MyApp._MyAppState.initState()
  “ Setup MethodChannel handler
  “ addPostFrameCallback()
  |   _checkInitialRoute()
  “
Platform.invokeMethod('getInitialRoute')
  “
MainActivity.getInitialRoute()
  “ Returns "/alarm-ringing"
  “ Clears route from intent (prevent re-navigation)
  “
appRouter.go('/alarm-ringing')
  “
AlarmRingingScreen displays
```

**Scenario B: App is in FOREGROUND**

```
AlarmForegroundService.launchAlarmActivity()
  “ startActivity(MainActivity)
  |   Activity already running
  “
MainActivity.onNewIntent()
  “ Detect route="/alarm-ringing"
  |   isAlarmRinging = true
  “ Show over lockscreen
  “ setIntent(intent) - update intent
  “
methodChannel.invokeMethod("navigateToRoute", "/alarm-ringing")
  “
MyApp._setupMethodCallHandler() receives call
  “
appRouter.go('/alarm-ringing')
  “
AlarmRingingScreen displays
```

**Also: Lifecycle Observer Backup**

```
App resumes (from background/notification tap)
  “
MyApp.didChangeAppLifecycleState(AppLifecycleState.resumed)
  “
_checkInitialRoute() called
  “
If route still exists ’ navigate to /alarm-ringing
```

**Key Classes:**
- **android/app/src/main/kotlin/com/example/willup/MainActivity.kt:25** - `onCreate()` handles killed app case
- **android/app/src/main/kotlin/com/example/willup/MainActivity.kt:58** - `onNewIntent()` handles foreground app case
- **lib/main.dart:46** - `didChangeAppLifecycleState()` handles resume case
- **lib/main.dart:54** - `_checkInitialRoute()` queries and clears route
- **lib/main.dart:68** - `_setupMethodCallHandler()` listens for native calls

---

### 4. Alarm Ringing Screen

**Display:** Full-screen black UI with alarm icon, time, and "Start Missions" button

```
AlarmRingingScreen.initState()
  “
WakelockPlus.enable()
  “ Prevent screen from sleeping
  “
Audio plays from AlarmForegroundService
  “ (Native side, not Flutter)
  “
User interactions:
  “ Back button ’ BLOCKED (PopScope canPop: false)
  “ Volume keys ’ BLOCKED (MainActivity.onKeyDown)
  “ "Start Missions" ’ Navigate to /missions
```

**Key Classes:**
- **lib/features/alarm/presentation/alarm_ringing_screen.dart:1** - Full-screen alarm UI
- **android/app/src/main/kotlin/com/example/willup/MainActivity.kt:78** - Volume/back key blocking

---

### 5. Mission Completion & Alarm Stop

**When:** User completes all required missions

```
MissionsScreen - All missions completed
  “
NativeAlarmService.stopAlarmService()
  “ MethodChannel call: 'stopAlarmService'
  “
MainActivity.stopAlarmService handler
  “ Send ACTION_STOP_ALARM to service
  |   startForegroundService(stopIntent)
  “
AlarmForegroundService.onStartCommand(ACTION_STOP_ALARM)
  “
AlarmForegroundService.stopAlarmAndService()
  “ (Step 1) Stop MediaPlayer
  |   mediaPlayer.stop()
  |   mediaPlayer.release()
  “ (Step 2) Stop Vibrator
  |   vibrator.cancel()
  “ (Step 3) Clear alarm state
  |   SharedPreferences.clear()
  “ (Step 4) Stop foreground service
  |   stopForeground(STOP_FOREGROUND_REMOVE)
  |   stopSelf()
  “
Service destroyed
  “
MainActivity.isAlarmRinging = false
  “ Re-enable volume keys
  “
WakelockPlus.disable()
  “ Allow screen to sleep again
```

**Key Classes:**
- **lib/core/services/native_alarm_service.dart:38** - `stopAlarmService()` method
- **android/app/src/main/kotlin/com/example/willup/MainActivity.kt:132** - Stop handler
- **android/app/src/main/kotlin/com/example/willup/AlarmForegroundService.kt:267** - Cleanup logic

---

## State Management

### Alarm Active State
Stored in **SharedPreferences** (`alarm_state`)
- `active_alarm_id`: Currently ringing alarm ID (-1 if none)
- `alarm_timestamp`: When alarm started ringing

**Why SharedPreferences?**
- Persists across service restarts
- Survives app being killed
- Queryable from both MainActivity and AlarmForegroundService

**Key Methods:**
- `AlarmForegroundService.isAlarmActive(context)` - Check if any alarm is ringing
- `AlarmForegroundService.getActiveAlarmId(context)` - Get ringing alarm ID
- `saveAlarmState(id)` - Save when alarm starts
- `clearAlarmState()` - Clear when alarm stops

---

## Permissions & System Requirements

### Required Permissions (AndroidManifest.xml)

1. **USE_FULL_SCREEN_INTENT** (Android 12+)
   - Allows notifications to auto-launch activity
   - User must grant in Settings ’ "Display over other apps"
   - Checked at runtime via `NotificationManager.canUseFullScreenIntent()`

2. **SCHEDULE_EXACT_ALARM** (Android 12+)
   - Required for `setExactAndAllowWhileIdle()`
   - Auto-granted on install

3. **WAKE_LOCK**
   - Keep screen on during alarm
   - Used by WakelockPlus plugin

4. **VIBRATE**
   - Vibration patterns

5. **FOREGROUND_SERVICE**
   - Required for foreground service

6. **FOREGROUND_SERVICE_SPECIAL_USE**
   - Alarm is a "special use" foreground service
   - Declared in manifest

7. **POST_NOTIFICATIONS** (Android 13+)
   - Show notifications
   - Runtime permission

8. **DISABLE_KEYGUARD**
   - Dismiss lock screen

9. **SYSTEM_ALERT_WINDOW**
   - Show over other apps

### MainActivity Launch Modes

**android:launchMode="singleTask"**
- Ensures only one MainActivity instance exists
- `onNewIntent()` called when already running
- Intent extras updated via `setIntent(intent)`

**android:taskAffinity=""**
- Separate task from other apps
- Ensures alarm screen is isolated

**android:showWhenLocked="true"**
**android:turnScreenOn="true"**
- Manifest-level flags for showing over lockscreen
- Supplemented by runtime flags in `showOverLockscreen()`

---

## Key Architectural Decisions

### Why Foreground Service?

1. **Background Launch Exemption**: Foreground services can launch activities even from background (Android 10+)
2. **Persistent Audio**: Continues playing even if app is swiped away
3. **System Priority**: Less likely to be killed by system
4. **Notification Required**: Shows ongoing alarm notification

### Why Not Just Full-Screen Notification?

Full-screen intent notifications have issues:
- Require `USE_FULL_SCREEN_INTENT` permission (user must grant manually on Android 12+)
- Unreliable on some devices/manufacturers
- May show notification instead of auto-launching on some Android versions
- Not guaranteed to work from background

By using **foreground service + direct activity launch**, we guarantee the activity opens.

### Why MethodChannel for Navigation?

- Native side cannot directly manipulate Flutter routing
- When `onNewIntent()` fires, native must tell Flutter to navigate
- MethodChannel provides bidirectional communication:
  - **Native ’ Flutter**: `invokeMethod("navigateToRoute", route)`
  - **Flutter ’ Native**: `platform.invokeMethod('scheduleAlarm', {...})`

### Why Lifecycle Observer?

- Backup mechanism if MethodChannel call fails
- Handles edge case: user taps notification while app is paused
- Ensures navigation happens even if timing issues occur
- `didChangeAppLifecycleState(AppLifecycleState.resumed)` triggers check

---

## Testing Scenarios

###  App in Foreground
- Alarm fires ’ `onNewIntent()` ’ MethodChannel ’ Navigate

###  App in Background
- Alarm fires ’ Service starts ’ Launch activity ’ `onCreate()` ’ Navigate

###  App Killed
- Alarm fires ’ Service starts ’ Launch activity ’ `onCreate()` ’ Navigate

###  Device Locked
- Alarm fires ’ Activity shows over lockscreen ’ Screen turns on ’ Keyguard dismissed

###  Device in Doze Mode
- `setExactAndAllowWhileIdle()` ensures alarm fires
- `RTC_WAKEUP` wakes device from deep sleep

###  Notification Tapped
- Tap notification ’ Opens MainActivity with route ’ Navigate to alarm screen

###  Back Button Pressed
- `PopScope(canPop: false)` in Flutter
- `MainActivity.onKeyDown()` blocks in native
- User cannot dismiss alarm without completing missions

###  Volume Keys Pressed
- `MainActivity.onKeyDown()` intercepts when `isAlarmRinging == true`
- Returns `true` to block system handling

---

## File Reference Map

### Native Android (Kotlin)
- `android/app/src/main/kotlin/com/example/willup/MainActivity.kt` - Main Flutter activity, alarm routing, permissions
- `android/app/src/main/kotlin/com/example/willup/AlarmReceiver.kt` - Broadcast receiver, alarm trigger entry point
- `android/app/src/main/kotlin/com/example/willup/AlarmForegroundService.kt` - **Core alarm service**, audio, vibration, activity launch
- `android/app/src/main/AndroidManifest.xml` - Permissions, activity configuration, service registration

### Flutter (Dart)
- `lib/main.dart` - App entry point, lifecycle observer, MethodChannel setup, routing logic
- `lib/app/router.dart` - go_router configuration, route definitions
- `lib/core/services/native_alarm_service.dart` - MethodChannel interface to native alarm functions
- `lib/features/alarm/presentation/alarm_ringing_screen.dart` - Alarm UI, wakelock, mission navigation
- `lib/features/missions/missions_screen.dart` - Mission completion, alarm stop trigger

---

## Debugging Tips

### Check Logs
```bash
adb logcat | grep -E "AlarmReceiver|AlarmForegroundService|MainActivity|AlarmFlow"
```

### Key Log Messages
- `AlarmReceiver: Alarm received!` - Alarm fired
- `AlarmForegroundService: MainActivity launched from service` - **Critical success point**
- `MainActivity: onCreate called with route: /alarm-ringing` - Activity opened
- `AlarmFlow: Initial route from native: /alarm-ringing` - Flutter detected route
- `AlarmFlow: Navigating to alarm ringing screen` - Navigation triggered

### Common Issues

**No activity launch from background:**
- Check `USE_FULL_SCREEN_INTENT` permission granted
- Verify foreground service is actually starting
- Ensure `launchAlarmActivity()` is being called in service

**Activity launches but no navigation:**
- Check MethodChannel handler is set up
- Verify `_checkInitialRoute()` is called after frame rendered
- Check route is not being cleared too early

**Audio not playing:**
- Check `alarm.mp3` exists in `android/app/src/main/res/raw/`
- Verify `MediaPlayer.prepare()` succeeds
- Check audio stream is `USAGE_ALARM` not `USAGE_MEDIA`

**Alarm doesn't trigger when device is sleeping:**
- Use `setExactAndAllowWhileIdle()` not `setExact()`
- Use `RTC_WAKEUP` not `RTC`
- Ensure `SCHEDULE_EXACT_ALARM` permission granted

---

## Future Improvements

1. **Multiple Alarms**: Currently uses alarm ID but no multi-alarm UI
2. **Snooze Feature**: Not implemented yet
3. **Custom Alarm Sounds**: Hardcoded to `alarm.mp3`
4. **Mission Assignment**: Currently hardcoded in missions screen
5. **Alarm History**: No tracking of completed alarms
6. **AI Validation**: Stubbed for MVP, needs real implementation
7. **iOS Support**: Currently Android-only

---

## Summary

The alarm system works by leveraging **Android's foreground service exemption** to launch activities from background. The critical fix was moving `startActivity()` from the BroadcastReceiver to the ForegroundService, which has the necessary permissions to open the app even when it's in the background or killed.

**Key Flow:** AlarmManager ’ AlarmReceiver ’ AlarmForegroundService ’ **startActivity(MainActivity)** ’ Flutter Navigation ’ AlarmRingingScreen

This architecture ensures reliable alarm triggering across all app states and Android versions 10+.
