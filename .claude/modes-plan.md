# Modes Feature – Product & Implementation Plan (with Template Flow)

## Step 1 – Base Layout (Modes Feature)

- Add a new **Modes** entry to the Home “Features” list.
- Create three screens:
  - **ModesPage** (list of modes) with a bottom-right **+** button.
  - **ModeSettingScreen** (settings with toggle/nav cards and **Type** control).
  - **ModeScheduleScreen** (reuses the Set Alarm page structure but swaps option rows).
- Keep Android-only for now (no iOS code paths).

---

## Step 2 – Home “Modes” Card

- Add a new card under **Features**:
  - **Title:** Modes
  - **Subtitle:** Modes such as Pre-Sleep & Focus sessions
  - **Icon:** tune or custom glyph
  - **Action:** `onTap → push('/modes')`
- Visual style matches other feature cards.

---

## Step 3 – ModesPage (List + FAB)

- On first open, seed two default items (**cannot be deleted**):
  - **Pre-Sleep**
  - **Focus**
- Use a **ListView** of rounded Mode tiles:
  - Leading icon: **moon** for Pre-Sleep, **mortarboard** for Focus.
  - Title: Mode name
  - Subtitle: “<duration> min • White noise” (only show bullet if enabled)
  - Tap → open **ModeSettingScreen** with that mode prefilled.
- **Floating Action Button** at bottom-right:
  - Icon: **+**
  - **Tap → open Template Picker** (see Step 4) and then navigate to **ModeSettingScreen** with a pre-seeded draft.

---

## Step 4 – Template Picker (Recommended Flow)

- On FAB tap, show a **bottom sheet / modal** with three template cards:
  - **Pre-Sleep** — “Wind down with white noise” (defaults: duration 45m, whiteNoise ON, DND ON, blocker OFF, strict OFF)
  - **Focus** — “Block distractions and lock in” (defaults: duration 50m, whiteNoise OFF, DND ON, blocker ON, strict ON)
  - **Custom** — “Start from scratch” (defaults: duration 30m, all options OFF)
- Selecting a card creates a **draft Mode** with those defaults and **pushes ModeSettingScreen**.
- Implementation note: keep templates in a helper like `applyTemplate(ModeType type, {Mode? base})`.

---

## Step 5 – Base Layout (ModeSettingScreen)

- Create **ModeSettingScreen**.
- Use a **SingleChildScrollView → Column** for vertical scrolling.
- Sections (in order):
  - **Type Selector** (segmented control: Pre-Sleep / Focus / Custom)
    - When user changes type: prompt **“Apply template defaults or keep current values?”**
      - **Apply** → overwrite fields with template defaults.
      - **Keep** → only change the `type` label; keep current values.
  - **Mode Name Input** (on top)
  - **Schedule** (row with **switch** and chevron → opens **ModeScheduleScreen**)
  - **Duration Selector** (wheel/slider for hours & minutes)
  - **Mode Options** (toggle / nav cards):
    - White Noise
    - App Blocker (master switch + nav to picker)
    - Do Not Disturb
    - Strict Mode
  - **Start Now** button (saves then launches a running session UI)
- If the screen was opened with an existing mode, prefill all fields.
- **Note:** The **Stop** action belongs on the **Running Session** screen (not here) to avoid conflict with **Strict Mode**.

---

## Step 6 – ModeScheduleScreen (Schedule)

- Link from ModeSettingScreen’s **Schedule** row.
- Mirrors the Alarm editor layout.
- Include:
  - **Daily** checkbox (selects all days when ON)
  - **Day Selector** chips (Su–Sa) when Daily is OFF
  - **Time Picker** (AM/PM)
- **Save** button (large primary) that persists schedule and returns to ModeSettingScreen.

---

## Step 7 – Mode Name Input

- TextField with placeholder: “Please fill in the mode name”.
- Prefill with sensible defaults per template; for Custom → “My Mode”.
- Include a clear (✕) affordance and use app theme styling.

---

## Step 8 – Mode Options (Toggle / Nav Cards)

- **White Noise**

  - Switch on/off.
  - Subtitle: “Play soothing sound during session”.
  - Store boolean only; playback wired later.

- **App Blocker**

  - **Master switch** on/off.
  - Tap row → app-picker modal/page.
  - Subtitle: “No apps selected”, “No apps blocked”, or “N apps selected”.
  - Keep selections even if switch is OFF (ignored while OFF).

- **Do Not Disturb**

  - Switch on/off.
  - Subtitle: “Silence notifications (Android DND; stub for now)”.
  - Store flag only; integrate Notification Policy later.

- **Strict Mode**

  - Switch on/off.
  - Subtitle: “Prevent stopping early (UI-only in MVP)”.
  - In Running Session, hide/disable **Stop** when enabled.

- Each row is a rounded card-like **ListTile/SwitchTile**. Entire row tappable; switches on the right.

---

## Step 9 – Save Button

- Add a large primary **“Save”** button at the bottom (like Alarm editor save button).
- On press:
  - Create or update the Mode object.
  - `pop()` back to ModesPage and refresh the list.

---

## Step 10 – Validate

- **Name** not empty.
- If **schedule.enabled == true**:
  - Ensure **duration > 0**.
  - Check **time overlap** with other modes that also have **enabled** schedules (same day set + overlapping time window).
  - If conflict, block save with a clear message.
- If **App Blocker** is ON with **no selected apps**, allow save but show an inline hint (“No apps selected yet”).

---

## Step 11 – Data Model & Persistence (MVP)

- **Mode fields:**
  - `id: String (uuid)`
  - `name: String`
  - `type: enum { preSleep, focus, custom }` _(optional but recommended)_
  - `duration: Duration`
  - `whiteNoise: bool`
  - `appBlockerEnabled: bool`
  - `blockedPackages: List<String>`
  - `doNotDisturb: bool`
  - `strictMode: bool`
  - `schedule: { enabled: bool, daily: bool, days: List<int>|bitmask, timeOfDay: { hour:int, minute:int, isAm:bool } }`
  - `isBuiltIn: bool` _(true for seeded Pre-Sleep / Focus)_
  - `createdAt / updatedAt: DateTime?`
- **Repository:**
  - `getAll(), seedDefaultsIfEmpty(), upsert(mode), delete(id)`
  - Prevent deletion when `isBuiltIn == true`.
  - Store all modes as JSON under a key like `modes_v1`.

---

## Step 12 – Visual & UX Notes

- Schedule page mirrors Set Alarm (big picker area → options → big Save).
- Use the app’s dark theme and rounded surfaces consistent with existing cards.
- Chips, buttons, and tiles should match spacing/typography of the Alarm screen.
- Icons: **moon** (Pre-Sleep), **school/hat** (Focus), **music_note** (White Noise), **block** (App Blocker), **notifications_off** (DND), **lock** (Strict).

---

## Step 13 – QA Checklist

- Home shows **Modes** card; tapping opens **ModesPage**.
- ModesPage initially lists **Pre-Sleep** and **Focus**; they are **non-deletable**.
- FAB → **Template Picker**; selecting a template opens **ModeSettingScreen** with defaults applied.
- Editing an existing mode pre-fills fields; **Type** control present at top.
- Changing **Type** prompts: **Apply defaults** vs **Keep current**; both paths work correctly.
- ModeSettingScreen sections present in order:
  - Type selector
  - Mode name input
  - Schedule (switch + nav)
  - Duration picker
  - White Noise / App Blocker / Do Not Disturb / Strict Mode
  - Start Now
- ModeScheduleScreen sections present:
  - Daily checkbox
  - DaySelector chips (when Daily OFF)
  - TimePicker (AM/PM)
  - Save button
- Validation (Name, enabled-schedule overlap) works and shows clear messages.
- Selections persist across app restarts.
- Schedule page UI parity with Set Alarm layout (spacing, rounded cards, large CTA).
