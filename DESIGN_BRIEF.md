# Design Brief for WillUp App UI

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

### Color Palette (Dark Theme Only)

**Primary Colors (Teal/Cyan)**
- Main Primary: #77DAC8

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


### Technical Notes

- Built with Flutter / Material Design 3
- Must work on iOS and Android
- Wake-up experience should be bright enough to wake but not jarring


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
