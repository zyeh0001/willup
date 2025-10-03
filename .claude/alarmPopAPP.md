That happens because the alarm only starts a Service (to play sound) but doesn’t explicitly launch an Activity to show your app’s UI. Android separates background execution (services) from foreground UI (activities).

⸻

Why this happens
	•	AlarmManager → BroadcastReceiver → Service
→ This part is working: it plays the sound even if the app is in background/killed.
	•	But Android will not automatically launch an Activity unless you tell it to.
	•	That’s why you only hear sound but don’t see your “alarm screen.”

⸻

✅ Correct design to show your app screen when alarm goes off

When the alarm fires, your BroadcastReceiver (or Service) must explicitly start an Activity.

1. Use BroadcastReceiver as entry point


```class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Start the service to play sound
        val serviceIntent = Intent(context, AlarmService::class.java)
        ContextCompat.startForegroundService(context, serviceIntent)

        // Launch the alarm Activity
        val activityIntent = Intent(context, AlarmActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or
                     Intent.FLAG_ACTIVITY_CLEAR_TOP or
                     Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS)
        }
        context.startActivity(activityIntent)
    }
}```

2. Alarm Activity setup

In your AlarmActivity:
	•	Add window flags to show over lockscreen:

```window.addFlags(
    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
)```
	•	Embed your Flutter page here (if using FlutterActivity or FlutterFragment).

3. ForegroundService (sound + vibration)

This runs independently so sound continues even if UI is dismissed accidentally.

⸻

Which Service should you use?
	•	ForegroundService = for playing sound, vibration, keeping process alive.
	•	Activity (not Service) = for showing your UI/task page.

So the pattern is:
	1.	BroadcastReceiver triggered by AlarmManager.
	2.	Start ForegroundService → sound & vibration.
	3.	Start Activity → show your app’s “stop alarm / complete mission” screen.

⸻

⚠️ Caveats
	•	On Android 10+, you must include android:exported="true" and proper Intent.FLAG_ACTIVITY_NEW_TASK when launching Activity from background.
	•	On Android 12+, background activity launch restrictions apply. Workarounds:
	•	Use a full-screen notification (NotificationCompat.Builder.setFullScreenIntent) → recommended official way.
	•	This launches your AlarmActivity when the alarm triggers, even if app is killed.

⸻

✅ Answer in short:
You should still use ForegroundService to play alarm sound, but to open your app to a certain page when the alarm goes off, you must either:
	1.	Explicitly startActivity() for your AlarmActivity from the BroadcastReceiver (with FLAG_ACTIVITY_NEW_TASK), OR
	2.	(better for Android 10+) use a full-screen notification tied to your AlarmActivity, so the system will reliably bring your UI to the front when the alarm fires.

⸻
