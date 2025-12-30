Modes – Create/Edit UX + Audio Updates (Implementation Spec)

A) Create New Mode Flow
	1.	Remove “Select Mode Type” bottom sheet
	•	When user taps “+” to create a new mode, do not show the bottom-up modal for selecting type (Sleep / Focus / Custom).
	•	Instead, navigate directly to the Mode Settings page in Create state.
	2.	All newly created modes are Custom by default
	•	No UI needed for selecting type during creation.

⸻

B) Mode Settings Page (Edit/Create)
	3.	Remove the “Type” section entirely
	•	Delete the segmented control (Pre-Sleep / Focus / Custom) and the helper text (“Built-in modes keep their original type.”).
	•	Result: Mode settings page is the same for default + custom modes (with small conditional behavior described below).
	4.	Default mode naming rule
	•	Sleep and Focus names are not editable (locked).
	•	Custom modes can be renamed as usual.
	•	(If name input exists, disable it or make it read-only for default modes.)

⸻

C) Audio / White Noise Section (All Modes)
	5.	Add external music as an audio option in Mode Settings
	•	In the “White Noise” (audio) setting, add a new option: External Music Source.
	•	This option already exists in the Sleep Timer page; reuse the same selector + integration logic if possible.
	•	Audio options should be available for all modes (Sleep, Focus, Custom):
	•	None / Off
	•	White Noise
	•	External Music (system/Spotify/etc — whatever the Sleep Timer already supports)
	6.	Implement “stop external music when mode ends” logic (logic implementation is done in sleep timer feature check lib/features/sleep_timer )
	•	When a mode session ends, if audio source is External Music, stop playback (same behavior as existing Sleep Timer stop logic).
	•	Ensure stop logic triggers on:
	•	Natural session end (duration reached)
	•	Any forced termination path (if non-strict mode allows stopping early)

⸻

D) Sleep Mode Only: Explanatory Note (No New Controls)
	7.	Add a Sleep-only explanatory note under the audio section
	•	On Mode Settings page, only when editing Sleep mode:
	•	Show a short note under the audio selector (or under the White Noise card) explaining the special behavior.
	•	Suggested copy (can tweak):
	•	“Sleep mode behavior: Audio will automatically stop when the session ends.”
	•	Important: this is informational only — do not add a toggle or extra configuration.
	8.	Keep Focus mode UI identical to Custom
	•	No special note or additional UI for Focus.
	•	Focus remains a default template-like mode with the same settings structure.

    E) Three-Dot Menu (Overflow Menu) Consistency
	9.	Unify overflow menu UI with Alarms page
	•	The three-dot (⋮) menu used on Modes cards must use the same dropdown / menu component as the one used on the Alarms page.
	•	Visual style, spacing, animation, and interaction behavior should be identical.
	•	If needed, refactor the alarms dropdown into a shared widget/component and reuse it in Modes to ensure long-term consistency.
	•	No functional changes to menu options (Edit / Delete rules remain the same); this is a UI consistency change only.

⸻

F) Discard Changes Modal Consistency
	10.	Align Discard Changes modal with Start Mode modal design

	•	Update the Discard Changes confirmation modal to match the new Start Mode confirmation modal design system:
	•	Same layout
	•	Same typography scale
	•	Same spacing and button alignment
	•	Button rules:
	•	Discard remains the destructive action and should be styled in red
	•	Cancel remains secondary (text or non-filled)
	•	Do not use the old alert-style modal or mismatched button styles.