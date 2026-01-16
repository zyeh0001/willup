# Design Brief for WillUp App UI Upgrade

## App Overview

**WillUp** is a mission-based alarm clock app designed to train willpower and help users own their morning.

**Tagline:** "Train your will. Own your morning."

### Core Features

**1. Mission Alarms**
Alarms that require completing real-world tasks before dismissal:
- Mirror selfie (camera + AI validation)
- Shake phone (accelerometer-based)
- Draw perfect shape (touch canvas)

**2. Modes**
Sleep, Focus, and custom modes with:
- App blocking
- White noise playback
- Do-not-disturb
- Strict mode (non-dismissible)

---

## Current Design System (Keep These)

### Color Palette (Dark Theme Only)

**Primary Colors (Teal/Cyan)**
- Main Primary: #77DAC8
- Secondary Primary: #88DECE

**Surface Colors**
- Background: #121212 (near black)
- Card Background: #282828 (dark gray)
- Elevated Surface: #3F3F3F (medium gray)
- Borders/Dividers: #575757 (gray)

**Text Colors**
- Primary Text: #FFFFFF (white)
- Secondary Text: #B3B3B3 (light gray)

**Semantic Colors**
- Error/Danger: #9C2121 (dark red)
- Success: #22946E (dark green)
- Warning: #A87A2A (dark gold)

**Mission Accent Colors**
- Selfie Mission: #42A5F5 (blue)
- Shape Mission: #AB47BC (purple)
- Shake Mission: #FF9800 (orange)

---

## Current UI Patterns

### Layout & Navigation

- Bottom navigation with 2 tabs (Alarms, Modes)
- Card-based lists for alarm cards and mode tiles
- Floating Action Button (bottom-right) for adding new items
- Bottom sheets for pickers and modals
- Full-screen overlays for alarm ringing and mission execution

### Component Styling

- Border radius: 12-16px for cards, 8-12px for buttons
- Padding: 16px screen edges, 12px between cards
- Typography: Bold headings, regular body, secondary gray for hints
- Icons: 24px standard, 28-32px for emphasis

### Key Screens

**1. Alarms List**
Grid of alarm cards displaying time, days, and toggle switch

**2. Alarm Card**
- Large time display (12-hour format with AM/PM)
- Day indicator using M•T•W•T•F•S•S pattern (dots above selected days)
- Alarm name (optional)
- Three-dot menu for actions

**3. Modes List**
Tiles showing icon, duration, schedule info, and active badge

**4. Create/Edit Screens**
Sectioned forms using option cards for each setting

**5. Alarm Ringing Screen**
Full-screen with snooze button and "Start Mission" button

**6. Mission Execution Screens**
Immersive full-screen experience with progress feedback and countdown timer

**7. Mode Session Screen**
Full-screen countdown display with white noise controls and pause/stop buttons

---

## Design Constraints

### Must Keep

- Dark theme only (no light mode)
- Primary teal/cyan accent color (#77DAC8)
- Mission-specific accent colors (blue, purple, orange)
- Card-based content organization
- Bottom navigation with 2 tabs
- Full-screen immersive experiences for alarm/mission screens

### Technical Notes

- Built with Flutter / Material Design 3
- Must work on iOS and Android
- Wake-up experience should be bright enough to wake but not jarring
- App blocking screens should be calming (discourage phone use)

---

## Design Goals for Upgrade

1. **Modernize visual style** while keeping the dark + teal identity
2. **Improve hierarchy** with better visual distinction between primary and secondary actions
3. **Enhance card designs** with more depth, subtle gradients, or glassmorphism if appropriate
4. **Refine typography** and consider a distinctive display font for time/countdown
5. **Polish micro-interactions** with smooth state transitions and loading states
6. **Strengthen brand identity** to make the app feel more premium and unique

---

## User Context

**Primary use case:** User sets alarm at night, wakes up and must complete missions to dismiss alarm.

### Key Moments to Design For

**Setting an alarm before sleep**
- Mood: Calm, focused
- User is relaxed and preparing for bed

**Waking up to alarm ringing**
- Mood: Attention-grabbing but not aggressive
- User is groggy and needs clear visual cues

**Completing missions half-awake**
- Mood: Clear, high contrast, minimal cognitive load
- User needs simple, obvious interactions

**Activating a mode for sleep/focus**
- Mood: Calm, reassuring
- User wants confidence the mode is active

**In-mode session screen**
- Mood: Minimal distractions, ambient
- User should feel encouraged to stay off their phone

---

## Deliverables Requested

### Required Screens & Components

1. **Alarm card** component
2. **Alarm ringing** screen
3. **Mission execution** screens (selfie, shake, shape)
4. **Mode list tile** component
5. **Mode session** screen
6. **Shared components** (buttons, cards, inputs)

### Optional

- Icon style guidelines
- Illustrations
- Motion/animation guidelines

---

## Additional Context

### Alarm Card Details

- Shows alarm time in large, bold format (e.g., "7:30 AM")
- Day selector shows which days are active using dot notation
- Single day displays full name (e.g., "SUN")
- Multiple days show first letter with dots above selected (M•T•W)
- Toggle switch to enable/disable alarm
- Three-dot menu with Duplicate and Delete options

### Mission Flow

1. Alarm rings → User sees ringing screen
2. User taps "Start Mission" → Alarm pauses
3. 30-second inactivity timer starts
4. User completes mission → Validation runs
5. Success → Alarm dismissed
6. Timeout or failure → Return to ringing screen

### Mode Session Details

- Shows countdown timer or current time
- White noise animation in corner
- Pause and Stop buttons (hidden in strict mode)
- Mute button always visible
- Appears as overlay when user tries to open blocked app
