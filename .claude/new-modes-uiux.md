Modes Feature – UI/UX Change Specification

Scope

This document describes required UI/UX changes for the Modes feature. These changes affect:
	•	Modes list page
	•	Mode cards
	•	Mode start flow
	•	Mode settings access

⸻

1. Start Mode Interaction (Remove Quick Start)

Current
	•	A “Quick Start” section exists
	•	Each mode card has a toggle or separate start control

New Behavior
	•	Remove the Quick Start section entirely
	•	Starting a mode is done by tapping the mode card itself

On Mode Card Tap
	•	Show a confirmation modal
	•	Modal content:
	•	Title: Start <Mode Name>?
	•	Body content:
	•	Mode duration (e.g. “Runs for 90 minutes”)
	•	Calculated end time (e.g. “Ends at 10:30 PM”)
	•	Primary CTA: Start Mode
	•	Secondary CTA: Cancel

Strict Mode Indicator
	•	If the mode is configured as strict mode:
	•	Display a red warning note in the modal:
“⚠️ This is a strict mode. It cannot be paused or stopped once started.”

⸻

2. Mode Card Settings (Three-Dot Menu)

Add
	•	A three-dot (⋮) settings icon on every mode card
	•	Same visual style and placement as the alarms page settings icon

Menu Options

Default Modes (Sleep, Focus)
	•	Options:
	•	Delete

Custom Modes
	•	Options:
	•	Edit
	•	Delete

Default modes cannot be edited, only deleted.

⸻

3. Remove Schedule Toggle from Mode Cards

Current
	•	Each mode card has a toggle to turn schedule on/off

New Behavior
	•	Remove the schedule on/off toggle from all mode cards
	•	Schedule can only be enabled/disabled inside the Mode Settings page

⸻

4. Mode Card Information Display Rules

Scheduled Modes

If a mode has a schedule configured:
	•	Display:
	•	Active days (e.g. M T W T F S S)
	•	Highlight or bold active days
	•	Mode duration (e.g. 90 min)
	•	Do NOT display text like “Schedule On / Schedule Off”

Non-Scheduled Modes

If a mode does NOT have a schedule:
	•	Display:
	•	Only the mode duration (e.g. 60 min)
	•	Do NOT display any schedule-related text

⸻

Summary of Removals
	•	Remove Quick Start section
	•	Remove schedule toggle from mode cards
	•	Remove “schedule on / off” labels from mode cards

⸻

UX Intent (Important for Implementation)
	•	Mode cards are now action-first (tap = start)
	•	Scheduling is configuration-only, not a quick toggle
	•	Clear separation between:
	•	Starting a mode
	•	Configuring a mode
	•	Strict modes must clearly communicate irreversibility


make sure after all the changes the feature logic remain the same ( only the ui/ux change, it shouldn't break any functionalities)
