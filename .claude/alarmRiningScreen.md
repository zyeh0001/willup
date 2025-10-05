Alarm Ringing Screen (WillUp)

Feature: Alarm Ringing Screen
App: WillUp (Flutter, Riverpod architecture)
Goal: Create a persistent, immersive alarm ringing screen that forces user interaction before dismissal.

⸻

🎨 UI Requirements

When the alarm fires, open a full-screen AlarmRingingScreen that overlays the lock screen and keeps the device awake.

Layout:
	•	Current Time: Displayed large and centered (bold, white text).
	•	Funny / Motivational Quote:
	•	Appears under the time in smaller font (white70).
	•	Randomly select one each time the screen opens.
	•	Include witty examples such as:
        ```const funnyQuotes = [
  "Coffee’s waiting. Don’t make it sad.",
  "You snooze, you lose. Literally.",
  "Your bed called — it said you’re clingy.",
  "Rise and grind… or rise and whine. Your call.",
  "Alarmy who? WillUp’s got you.",
  "Even your cat is judging you right now.",
  "Achievement locked: Wake Up on Time.",
  "Error 404: Motivation not found.",
  "Rise.exe has stopped responding. Restart manually.",
  "The early bird gets the worm. You’re late for lunch.",
  "Discipline loading… please wait.",
  "Mission control here — we’ve got liftoff problems.",
  "Train your will. Own your morning.",
  “No more someday. Today’s the day.”,“Wake up and level up.”, “Your dog’s already had breakfast twice.”, “The early bird gets the worm. You’re late for lunch.”, “AFK too long. Penalty incoming.”, “If success had a smell, it wouldn’t be your pillow.”, “You said ‘five more minutes’ an hour ago.”, “Keep sleeping. See where that gets you.”
];```
	•	Primary Button: “Start Mission” → navigates to /missions route.
	•	Secondary Button (Optional): “Snooze” → visible only if snooze is enabled for this alarm.
	•	Theme: Must follow WillUp dark Tiffany theme.


⸻

⚙️ Behavior Requirements

1️⃣ Wake Lock
	•	Keep the screen active using wake lock (no sleep or dimming).
	•	Use wakelock package or native flag equivalent.

2️⃣ Disable Back Button
	•	Wrap screen in WillPopScope(return false) so user cannot exit via back gesture.

3️⃣ Home Button / Overlay Comeback
	•	If the user presses Home, automatically bring the app back to front after a short delay (10–15 seconds).
	•	Use a persistent foreground service to monitor focus state.

Behavior:
	•	If AlarmRingingActivity goes background → trigger a “Bring to front” intent again.
	•	Add a small delay (5–15s) so it doesn’t feel like a bug if user briefly leaves.

Android Implementation:
```val intent = Intent(context, AlarmRingingActivity::class.java).apply {
    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
}
context.startActivity(intent)```

	•	Place this logic in AlarmForegroundService, monitoring onTaskRemoved / onDestroy of the ringing activity.
	•	Include a safeguard to prevent infinite relaunch loops (e.g., max 3 retries).

⸻

🧠 Force-Close Protection

4️⃣ If user force-closes the app (swipe up from Recents):
	•	Alarm sound must continue playing via ForegroundService + system alarm.
	•	When alarm triggers:
	•	AlarmReceiver → starts AlarmForegroundService → begins playing alarm audio (independent of Flutter).
	•	The service also launches AlarmRingingActivity (Flutter UI).
	•	If user swipes away the Flutter app:
	•	The service remains alive (foreground).
	•	Sound keeps looping until mission success broadcast stops it.
	•	When app restarts, mission state resumes automatically.

✅ Expected Result:
Even if the Flutter engine is killed, the alarm sound continues. When the user reopens WillUp, it should restore the mission flow state seamlessly.

⸻

🚀 Navigation Flow

Alarm fires →
  AlarmReceiver → AlarmForegroundService (sound on) →
    Launch AlarmRingingActivity (/alarm-ringing) →
      User taps “Start Mission” →
        Stop sound (via service broadcast)
        Navigate to /missions


🧱 Acceptance Criteria

✅ Screen opens over lock screen (turns on display).
✅ Wake lock keeps display active.
✅ Back/Home disabled or recovered automatically.
✅ Sound continues even if app is force-closed.
✅ Buttons perform correct routing actions.
✅ Visual design matches WillUp theme and quote rotation.