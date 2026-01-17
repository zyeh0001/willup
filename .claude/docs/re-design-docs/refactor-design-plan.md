You are improving an existing Alarms screen UI.
The goal is to make it feel iOS-like, clean, modern, and intentional, not Material-default.

Please apply the following changes carefully while keeping the existing feature set.

1️⃣ Alarm Card Layout
	•	Keep the alarm time as the primary visual element
	•	De-emphasise secondary text such as “Today”, “Tomorrow”, and repeat days using lighter color and smaller font

2️⃣ Add “Selected Mission” Section
	•	Inside each alarm card, add a new secondary row below the time:
	•	Label: “Mission”
	•	Value: Selected mission name (1 line max, ellipsis if overflow)
	•	Style it as secondary information (smaller font, muted color)
	•	Optional subtle icon is allowed, but must not compete with the time

3️⃣ Swap Toggle & Settings Icon
	•	Move the settings/more icon to the top-right of the card
	•	Move the enable/disable toggle to the lower-right area
	•	Settings should feel secondary; toggle should clearly communicate state

4️⃣ Toggle Visual Refinement
	•	Reduce toggle visual dominance:
	•	Slightly smaller size
	•	Softer contrast
	•	OFF state should be clearly inactive but not harsh
	•	Toggle should not compete with the alarm time visually

5️⃣ Card Styling
	•	Replace heavy shadows with:
	•	Subtle border OR
	•	Very soft elevation
	•	Corners should feel “sheet-like”, not material-heavy

6️⃣ Overall Feel
	•	Prioritise clarity, hierarchy, and calm spacing
	•	Avoid visual noise
	•	If unsure, bias toward less contrast and fewer visual elements

End result should feel closer to Apple Clock / iOS Reminders than Android Material Design.