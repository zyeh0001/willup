Mode Session Page Redesign (Modern Timer)

Context

We are redesigning the Mode Session page to feel like a modern, minimal clock / timer experience.
The current page shows too much information at once (timer, DND toggle, white noise, blocked apps list).
The goal is focus-first UI: the timer should dominate visually, and secondary controls should be hidden behind a settings icon.

This page exists in a mobile app and must support:
	•	Portrait
	•	Landscape (horizontal phone placement)

⸻

🧠 UX & Design Goals
	•	Strong visual focus on time
	•	Dark, modern background
	•	Subtle but clear animation showing time is actively ticking
	•	All secondary features hidden unless explicitly accessed
	•	Calm, “premium” feel (no clutter)

Think: modern clock app, focus mode, Apple / Nothing OS quality.

⸻

🧱 Page Structure (High Level)

1. Primary Element — Timer (Always Visible)
	•	Large, centered modern timer
	•	Dark background
	•	Timer must clearly feel “alive”
	•	Examples of acceptable animation (pick one or combine):
	•	Breathing glow / pulse synced to seconds
	•	Circular progress ring subtly animating
	•	Minute/second digit micro-morph animation
	•	Small looping “cute” animation in a corner (non-distracting)

Timer must adapt to:
	•	Portrait (center vertical)
	•	Landscape (center horizontal)

⸻

2. Primary Actions (Visible with Timer)

These actions should be always accessible, but visually minimal.
	•	▶️ Pause button
	•	Only enabled if strictMode === false
	•	⏹ Stop button
	•	Only enabled if strictMode === false
	•	🔇 Mute button
	•	Controls white noise sound only
	•	Visual state: muted / unmuted

Buttons should:
	•	Be icon-based
	•	Fade in/out subtly
	•	Never dominate the screen over the timer

⸻

3. Secondary Actions (Hidden Under Settings Icon)

All non-critical controls are hidden behind a settings icon (⚙️).

Settings Overlay / Sheet (preferred over modal)
Shows toggle-style controls:
	•	🌙 Do Not Disturb
	•	Toggle on/off
	•	🎧 White Noise
	•	Toggle on/off
	•	(Optional future-ready slots, but do NOT implement now)

Interaction:
	•	Tapping ⚙️ opens settings
	•	Tapping outside closes
	•	Tooltips or helper text explaining each toggle

⸻

4. Removed from Main View

The following must NOT appear on the main page:
	•	Blocked apps list
	•	Detailed session metadata
	•	Any long text descriptions

These may be accessible elsewhere in the app, but not on this page.

⸻

🎨 Visual & Motion Guidance
	•	Background: dark / near-black / deep blue
	•	Text: high contrast but soft (avoid harsh white)
	•	Animations:
	•	Smooth
	•	Looping
	•	Not distracting
	•	Must visually reinforce “time passing”
	•	Motion should pause when session is paused

⸻

📱 Responsiveness Requirements
	•	Must support:
	•	Portrait
	•	Landscape
	•	No layout breaking
	•	Timer scales appropriately
	•	Controls reposition logically (e.g., bottom vs side)

⸻

🔐 Logic Constraints
	•	If strictMode === true:
	•	Pause button hidden or disabled
	•	Stop button hidden or disabled
	•	Mute only affects white noise (not system sound)
	•	Settings toggles reflect real state immediately

⸻

✅ Acceptance Criteria
	•	Timer is the clear visual focus
	•	Secondary controls are hidden behind settings
	•	Pause/Stop correctly respect strict mode
	•	Subtle animation clearly shows time is active
	•	Works in portrait & landscape
	•	No clutter on main view
	•	Dark-mode-first design

⸻

🧪 Testing Notes
	•	Test strict mode on/off
	•	Test rotation mid-session
	•	Test toggling white noise while running
	•	Test pause → resume animation continuity