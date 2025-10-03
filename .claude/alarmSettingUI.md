Step 1 – Base Layout
	•	Create a new AlarmSetupScreen widget.
	•	Use a Column with scrollable content (SingleChildScrollView) to allow vertical scrolling if needed.
	•	Structure sections clearly:
	1.	Time Selector (scroll picker with AM/PM)
	2.	Daily / Weekday Selector
	3.	Alarm Name Input
	4.	Wake-up Missions
	5.	Alarm Options (Sound, Vibration, Snooze)
	6.	Save Button

⸻

Step 2 – Time Selector (Top Section)
	•	Implement a scrollable wheel-style picker for hour and minute.
	•	Use ListWheelScrollView or a package like cupertino_picker (but themed to match Material).
	•	Hours: 01 – 12
	•	Minutes: 00 – 59
	•	AM/PM toggle on the right side (radio or segmented control).
	•	Place the selected time centered, with inactive times faded out (similar to screenshot).

⸻

Step 3 – Daily & Weekday Selector
	•	Add a checkbox for “Daily” at the top of this section.
	•	If selected, auto-select all days.
	•	If unchecked, allow manual selection.
	•	Below, show a row of day chips (Su, Mo, Tu, We, Th, Fr, Sa).
	•	Use ChoiceChip or custom styled chips that toggle on/off.
	•	Highlight active days with primary theme color.

⸻

Step 4 – Alarm Name Input
	•	Add a TextField with a placeholder: “Please fill in the alarm name”.
	•	Use app theme for styling.
	•	Allow inline editing with clear button.

⸻

Step 5 – Wake-up Missions
	•	Section title: “Wake-up mission”.
	•	Allow up to 3 mission cards.
	•	Each mission is a card with icon + text.
	•	First card: pre-filled mission (e.g., Shake phone X times).
	•	Add “+ Add Mission” button that opens mission selection modal.
	•	If user already has 3 missions, disable the add button.

⸻

Step 6 – Alarm Options (Radio Cards)
	•	Add three toggleable radio-style cards:
	1.	Alarm Sound
	2.	Vibration
	3.	Snooze
	•	Each card should:
	•	Show title + short description.
	•	Have a switch to enable/disable.
	•	Be clickable to configure details (navigate to config page/modal).
	•	Example:
	•	Alarm Sound → opens sound picker.
	•	Vibration → basic/strong vibration pattern.
	•	Snooze → 5 min, 3 times.

⸻

Step 7 – Save Button
	•	Add a large primary button at bottom: “Save”.
	•	Use theme primary color (red or accent) for strong call-to-action.
	•	Make it fixed/sticky at bottom if possible.

⸻

🎨 Styling Notes
	•	Follow app theme as much as possible.
	•	Use theme colors for highlights (primary for selected states).
	•	Rounded corners for mission cards and day chips.
	•	Consistent spacing (EdgeInsets.symmetric(vertical: 12, horizontal: 16)).


⸻

🚀 Deliverables
	•	A fully functional AlarmSetupScreen.
	•	Replaces old native datetime picker.
	•	Responsive to different screen sizes.
	•	Modular components (TimePickerSection, DaysSelector, MissionList, OptionCards).