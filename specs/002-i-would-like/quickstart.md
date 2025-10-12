# Quickstart: Alarms List and Complete Alarm Configuration

**Feature Branch**: `002-i-would-like`
**Date**: 2025-10-12

## Prerequisites
- Flutter 3.35.5 or later installed
- Dart SDK 3.9.2 or later
- Android Studio / Xcode configured
- Device or emulator running (Android/iOS)
- Repository cloned and on branch `002-i-would-like`

## 1. Install Dependencies

```bash
# Navigate to project root
cd /path/to/willup

# Add required packages
flutter pub add freezed_annotation json_annotation hive hive_flutter riverpod flutter_riverpod timezone flutter_ringtone_player file_picker vibration

# Add dev dependencies
flutter pub add --dev build_runner freezed json_serializable

# Install dependencies
flutter pub get
```

## 2. Run Code Generation

```bash
# Generate freezed and json_serializable code for data models
flutter pub run build_runner build --delete-conflicting-outputs

# Expected generated files:
# - lib/features/alarm/models/alarm.freezed.dart
# - lib/features/alarm/models/alarm.g.dart
# - lib/features/alarm/models/alarm_instance.freezed.dart
# - lib/features/alarm/models/alarm_instance.g.dart
# - (and other model files)
```

## 3. Initialize Repository

```dart
// In lib/main.dart (before runApp)

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for alarm storage
  await Hive.initFlutter();

  // Initialize alarm repository
  await AlarmRepository.instance.init();

  // Initialize timezone data
  tz.initializeTimeZones();

  runApp(const ProviderScope(child: MyApp()));
}
```

## 4. Update Router Configuration

```dart
// In lib/app/router.dart

final router = GoRouter(
  initialLocation: '/alarms',  // Change from '/' to '/alarms'
  routes: [
    GoRoute(
      path: '/alarms',
      builder: (context, state) => const AlarmsPage(),
      routes: [
        GoRoute(
          path: 'create',
          builder: (context, state) => const CreateEditAlarmScreen(alarm: null),
        ),
        GoRoute(
          path: 'edit/:id',
          builder: (context, state) {
            final alarmId = state.pathParameters['id']!;
            final container = ProviderScope.containerOf(context);
            final alarm = container.read(alarmsProvider).firstWhere((a) => a.id == alarmId);
            return CreateEditAlarmScreen(alarm: alarm);
          },
        ),
      ],
    ),
    // Existing routes...
  ],
);
```

## 5. Run the App

```bash
# List available devices
flutter devices

# Run on specific device
flutter run -d <device-id>

# Or just run (auto-selects device)
flutter run
```

## 6. Test User Flows

### Flow 1: Create First Alarm
1. **Launch app** → Alarms list page appears (empty state)
2. **Tap FAB (+)** → Create alarm screen opens
3. **Set time**: Tap time card → Select "7:00 AM" → Confirm
4. **Select days**: Tap Monday, Wednesday, Friday → Days highlight with dots
5. **Enter name**: Type "Morning Workout"
6. **Configure sound**: Tap sound card → Select system ringtone "Default" → Save
7. **Enable snooze**: Tap snooze card → Set count to 3, interval to 5 min → Save
8. **Enable vibration**: Toggle vibration switch ON
9. **Enable extra load**: Toggle extra load switch ON
10. **Tap "Save"** → Returns to alarms list
11. **Verify**: Alarm card appears with "7:00 AM", "Morning Workout", "M•W•F" days

### Flow 2: Edit Existing Alarm
1. **Tap alarm card** → Edit alarm screen opens with pre-filled values
2. **Change time**: Update to "6:30 AM"
3. **Add day**: Tap Friday → Days now show "M•W•F"
4. **Change name**: Update to "Gym Session"
5. **Tap "Save"** → Returns to alarms list
6. **Verify**: Alarm card shows updated values

### Flow 3: Toggle Alarm Enable/Disable
1. **View alarm card** → Toggle switch is ON (enabled)
2. **Tap toggle** → Switch turns OFF
3. **Verify**: Alarm is disabled (no next trigger calculated)
4. **Tap toggle again** → Switch turns ON
5. **Verify**: Alarm re-enabled, next trigger recalculated

### Flow 4: Delete Alarm
1. **Tap ⋮ menu** on alarm card → Popup menu appears
2. **Tap "Delete"** → Confirmation dialog shows
3. **Tap "Delete"** → Alarm removed from list
4. **Verify**: Alarm disappears, list updates

### Flow 5: Alarm Triggers (Integration Test)
**Note**: This tests the existing alarm flow with new data models
1. **Create alarm** for current time + 1 minute
2. **Wait for alarm to fire** → AlarmRingingScreen appears
3. **Tap "Start Mission"** → MissionsScreen appears, alarm pauses
4. **Complete mission** → Tap "Finish Mission"
5. **Verify**: Alarm dismissed, returns to alarms list
6. **Check next trigger**: If recurring, next occurrence is calculated and displayed

## 7. Verify Persistence

```bash
# Stop the app
flutter run --stop

# Restart the app
flutter run

# Verify: All created alarms are still present in the list
# Verify: Alarm states (enabled/disabled) are preserved
# Verify: Next trigger times are correct
```

## 8. Check Logs for Debugging

```bash
# View logs during app execution
flutter logs

# Look for key events:
# - "Alarm repository initialized"
# - "Alarm scheduled: [id] at [time]"
# - "Next trigger calculated: [datetime]"
# - "Alarm saved to Hive: [id]"
```

## 9. Platform-Specific Verification

### Android
```bash
# Check alarm permissions
adb shell dumpsys alarm | grep willup

# Verify scheduled alarms
# Expected: Alarms show up in Android AlarmManager
```

### iOS
```bash
# Check notification permissions
# Settings → WillUp → Notifications → Verify "Allow Notifications" is ON

# Verify scheduled notifications
# Expected: Notifications appear in iOS notification center at trigger time
```

## 10. Common Issues & Fixes

### Issue: "Hive box not initialized"
**Fix**:
```dart
// Ensure Hive.initFlutter() and AlarmRepository.instance.init() are called in main()
await Hive.initFlutter();
await AlarmRepository.instance.init();
```

### Issue: "Build runner fails"
**Fix**:
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### Issue: "Next trigger not calculating"
**Fix**:
```dart
// Verify NextTriggerCalculator is called when alarm is saved
final nextTrigger = NextTriggerCalculator.calculateNext(alarm);
final updated = alarm.copyWith(nextTriggerAtLocal: nextTrigger);
await repository.upsert(updated);
```

### Issue: "Alarm doesn't fire in background"
**Fix**:
- Android: Verify SCHEDULE_EXACT_ALARM permission in AndroidManifest.xml
- iOS: Verify notification permissions granted
- Check AlarmSchedulerService logs for scheduling errors

### Issue: "Sound picker shows no ringtones"
**Fix**:
```dart
// Verify flutter_ringtone_player initialization
await FlutterRingtonePlayer.getSystemRingtoneSounds();
// If empty, check platform permissions
```

## 11. Success Criteria Checklist

- [ ] Alarms list page displays all created alarms
- [ ] Create alarm screen allows full configuration (time, days, name, sound, snooze, vibration)
- [ ] Edit alarm screen pre-fills existing alarm values
- [ ] Sound picker modal displays system ringtones + local music option
- [ ] Snooze config modal allows count (1-5) + interval selection
- [ ] Alarm cards show correct preview: time, name, days (M•T•W format)
- [ ] Toggle switch enables/disables alarms
- [ ] Delete alarm removes from list with confirmation
- [ ] Alarms persist across app restarts (Hive storage)
- [ ] Next trigger calculation works for one-time and weekly recurrence
- [ ] Multi-day alarms create single instance (not multiple)
- [ ] Alarm fires at scheduled time (integration with existing alarm ringing flow)
- [ ] Theme values used throughout (no hardcoded colors)
- [ ] UI follows existing patterns (card-based, bottom sheets, etc.)

## 12. Performance Benchmarks

Run these checks to verify performance goals:

```bash
# Measure app startup time
flutter run --profile --trace-startup

# Target: < 2 seconds from launch to alarms list display

# Measure alarm list rendering
# Target: 60fps with 100+ alarms in list

# Measure alarm scheduling latency
# Target: < 500ms from save tap to scheduled confirmation
```

## 13. Next Steps After Quickstart

1. **Test edge cases**:
   - Create alarm for past time (should schedule for next day/week)
   - Create 100+ alarms (test list performance)
   - Test timezone changes (alarm should adjust)

2. **Test mission integration**:
   - Create alarm with shake mission
   - Create alarm with selfie mission
   - Create alarm with voice mission
   - Verify 30-second inactivity timeout

3. **Test snooze functionality**:
   - Enable snooze, set max count to 3
   - Let alarm fire, tap snooze
   - Verify alarm re-fires after interval
   - Verify max snooze count enforced

4. **Test extra load (volume ramp)**:
   - Enable extra load
   - Let alarm fire
   - Verify volume increases from low to max over 30 seconds

## 14. Development Workflow

```bash
# 1. Make code changes
# 2. Hot reload (r in terminal)
flutter run

# 3. If model changes, regenerate code
flutter pub run build_runner build --delete-conflicting-outputs

# 4. Run analyzer
flutter analyze

# 5. Format code
dart format .

# 6. Commit changes
git add .
git commit -m "feat: implement alarm creation UI"
```

## 15. Rollback Instructions

If feature is broken and needs rollback:

```bash
# 1. Checkout main branch
git checkout main

# 2. Delete feature branch (if needed)
git branch -D 002-i-would-like

# 3. Clear Hive data (alarms will be lost)
# Android
adb shell run-as com.example.willup
rm -rf app_flutter/alarms.hive

# iOS
# Uninstall app and reinstall
```

---
## Quick Command Reference

```bash
# Install dependencies
flutter pub get

# Generate code
flutter pub run build_runner build --delete-conflicting-outputs

# Run app
flutter run

# Run analyzer
flutter analyze

# Format code
dart format .

# View logs
flutter logs

# Clean build
flutter clean

# Check devices
flutter devices
```

---
*Quickstart guide created: 2025-10-12*
*Follow these steps to test the alarm management feature end-to-end*
