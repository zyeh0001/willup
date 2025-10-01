# Step 2 – Alarm System (Core Wakeup Flow)

**Goal:** Implement the alarm scheduling and ringing flow that forces the user into the wakeup missions before dismissing.

---

## Step 2.1 – Alarm Scheduling Engine

### 1) Core Requirements
- Alarms must **trigger reliably** even if:
  - App is in background
  - App is killed
  - Device is locked
- Alarm must play **sound immediately**, show a **full-screen intent**, and keep ringing until user completes missions. (you can use a button to mimic the mission is done when click it)
- Focus on android first (if ios is easy to build then do it together)

### 2) Package Choice
- Use [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications) + [`timezone`](https://pub.dev/packages/timezone).
- On Android: Can use **exact alarms** (Android 12+) with `SCHEDULE_EXACT_ALARM` permission.

### 3) Setup Timezone
Create `lib/core/services/notification_service.dart`:
```dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _notifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onSelect,
    );
  }

  static void _onSelect(NotificationResponse response) {
    // TODO: Navigate user to AlarmScreen when tapped
  }

  static Future<void> scheduleAlarm({
    required int id,
    required DateTime dateTime,
    String? title,
    String? body,
  }) async {
    await _notifications.zonedSchedule(
      id,
      title ?? 'WillUp Alarm',
      body ?? 'Time to rise and complete your mission!',
      tz.TZDateTime.from(dateTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'alarm_channel',
          'Alarm Notifications',
          channelDescription: 'Channel for WillUp alarms',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('alarm'),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
```

### Step 2.2 – Alarm UI + Wake Lock
```dart
1) Full-Screen Alarm Page

Create features/alarm/presentation/alarm_screen.dart:
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key});
  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  @override
  void initState() {
    super.initState();
    // Prevent device from going back to sleep
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // disable back
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Good Morning!", style: Theme.of(context).textTheme.headline4),
              const SizedBox(height: 16),
              Text("Complete your missions to stop the alarm."),
              const SizedBox(height: 40),
              // TODO: Insert mission progress UI here
            ],
          ),
        ),
      ),
    );
  }
}
```

2) Prevent Dismiss Without Missions
	•	Disable back navigation (WillPopScope).
	•	Remove default close buttons from alarm notification.
	•	Keep a non-dismissable foreground notification while alarm is active.

```dart
const android = AndroidNotificationDetails(
  'alarm_channel',
  'Alarm Notifications',
  importance: Importance.max,
  priority: Priority.max,
  ongoing: true, // keeps it sticky
  autoCancel: false, // cannot swipe away
  fullScreenIntent: true,
);
```

3) Alarm Lifecycle Flow
	1.	User sets alarm.
	2.	App schedules notification with full-screen intent.
	3.	When alarm triggers → notification launches AlarmScreen.
	4.	Alarm sound plays continuously (looped).
	5.	User cannot close app or dismiss alarm until all missions complete.
	6.	On completion → stop sound, cancel notification, release wakelock.

⸻

Possible Issues & Solutions
	•	Android battery optimizations:
Some OEMs kill background tasks. Mitigation:
	•	Use androidScheduleMode: exactAllowWhileIdle.
	•	Provide user instructions to whitelist app in battery settings.
	•	iOS background execution:
No true alarms like Android. Workaround: rely on scheduled local notification with sound.
	•	Foreground service for alarm sound:
If flutter_local_notifications is unreliable for long loops, implement a foreground service (via native Kotlin/Swift or packages like android_alarm_manager_plus).


✅ Checklist for Step 2
	•	Init flutter_local_notifications with Android + iOS setup.
	•	Configure timezone-aware scheduling.
	•	Create AlarmScreen that blocks dismissal.
	•	Implement wakelock to keep screen awake.
	•	Make notification sticky & non-dismissable.
	•	Connect scheduled notification → opens AlarmScreen.
	•	Stop alarm only after missions complete.