# 📱 WillUp – MVP Project Plan

**Tagline:** Train your will. Own your morning.  
**Goal:** A mission-based alarm clock app that forces users to wake up by completing real-world tasks (e.g. mirror selfie, shake phone, voice affirmations, etc.). The app also includes pre-sleep and study modes with app blocking and white noise playback.

**Tech Stack:** Flutter (iOS + Android), Riverpod, Local Notifications, Camera, Audio, Speech-to-Text, AI integration (stubbed for MVP)

---

## ✅ Phase 1: Project Setup

### Step 1.1 – Environment & Tooling

- [ ] Initialize Flutter project using `flutter create willup`
- [ ] Set up GitHub repository with proper `.gitignore` and main branches
- [ ] Setup pubspec with core packages:
  - `flutter_local_notifications`, `riverpod`, `hooks_riverpod`, `go_router`, `shared_preferences`, `flutter_launcher_icons`, `freezed`, `json_serializable`, etc.
- [ ] Create `.env` handling if needed (use `flutter_dotenv`)
- [ ] Setup local dev scripts and CI pipeline (optional)

### Step 1.15 – Design & Theming Setup (Dark Theme MVP)

- Use **Material Dark Theme** as base (`Brightness.dark`)
- **Colors (Flutter built-ins):**
  - Background → `Colors.grey[900]` (≈ #121212)
  - Surface → `Colors.grey[850]` (≈ #1E1E1E)
  - Primary → `Colors.orange[400]` (≈ #FF9800)
  - Secondary → `Colors.teal[200]` (≈ #80CBC4)
  - Error → `Colors.red[200]` (≈ #CF6679)
  - OnBackground → `Colors.white`
  - OnSurface → `Colors.white70`
  - OnPrimary / OnSecondary → `Colors.black`
- **Font:** Google Fonts – **Inter**
- **Implementation Snippet:**

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: Colors.grey[900],
  colorScheme: ColorScheme.dark(
    background: Colors.grey[900]!,
    surface: Colors.grey[850]!,
    primary: Colors.orange[400]!,
    secondary: Colors.teal[200]!,
    error: Colors.red[200]!,
    onBackground: Colors.white,
    onSurface: Colors.white70,
    onPrimary: Colors.black,
    onSecondary: Colors.black,
  ),
  textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.grey[850],
    elevation: 0,
    iconTheme: const IconThemeData(color: Colors.white),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Colors.grey[850],
    selectedItemColor: Colors.orange[400],
    unselectedItemColor: Colors.grey,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.orange[400],
      foregroundColor: Colors.black,
      textStyle: const TextStyle(fontWeight: FontWeight.bold),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  ),
);
```

### Step 1.2 – Folder Structure & Architecture

- [ ] Adopt feature-first folder structure:
  ```
  lib/
  ├── features/
  │   ├── alarm/
  │   ├── missions/
  │   ├── pre_sleep/
  │   ├── study_mode/
  │   ├── settings/
  │   └── onboarding/
  ├── shared/
  ├── core/
  │   ├── services/
  │   ├── models/
  │   └── utils/
  └── app/
      ├── theme/
      └── router.dart
  ```
- [ ] Define `Riverpod` global providers
- [ ] Create basic `Mission` model (type, status, completedAt, etc.)

---

## 🔔 Phase 2: Alarm System (Core Wakeup Flow)

### Step 2.1 – Alarm Scheduling Engine

- [ ] Use `flutter_local_notifications` to:
  - Schedule alarms that ring even when app is in background or killed
  - Configure alarm sound, priority, wake-up intent
- [ ] Ensure alarm notification triggers foreground screen
- [ ] Handle persistent notification (non-dismissable) while alarm is ringing

### Step 2.2 – Alarm UI + Wake Lock

- [ ] Design dedicated full-screen `AlarmScreen` widget
- [ ] Disable back button and navigation during alarm
- [ ] Prevent snooze (make it opt-in toggle in settings later)
- [ ] Wake lock the screen (prevent device sleep) using `wakelock` package
- [ ] Show progress of missions needed to stop the alarm

---

## 🧩 Phase 3: Morning Missions Engine

### Step 3.1 – Shake Mission

- [ ] Use `shake` package or custom accelerometer logic
- [ ] Count shake events and show real-time progress (e.g. 23 / 50 shakes)
- [ ] Add logic to prevent fake shake events (e.g. timing & amplitude thresholds)
- [ ] When count reaches 50 → mark mission complete

### Step 3.2 – Mirror Selfie Mission

- [ ] Use `camera` or `image_picker` to open front camera
- [ ] Guide user to align their face (optional: face rectangle overlay)
- [ ] Take and preview selfie → submit
- [ ] Store image to local file system
- [ ] (Stub) Send image to `AIValidationService.validateMirrorSelfie(file)`
- [ ] Receive fake `valid: true/false` for now

### Step 3.3 – Water Photo Mission

- [ ] Open camera → capture image of water
- [ ] Confirm image and show success message
- [ ] (Stub) Validate via `AIValidationService.validateWaterGlass(file)`
- [ ] Show retry or complete based on mocked result

### Step 3.4 – Voice Affirmation Mission

- [ ] Generate 3 encouraging sentences from `AffirmationGenerator` (hardcoded for now)
- [ ] Display sentence and record voice using `speech_to_text`
- [ ] Convert speech to text and compare to target using string similarity
- [ ] If match score ≥ 70%, mark as complete
- [ ] Allow up to 3 tries per sentence

---

## 🌙 Phase 4: Pre-Sleep & Study Mode

### Step 4.1 – App Blocker (Stub MVP)

- [ ] Allow user to define blocked apps (e.g. TikTok, Instagram)
- [ ] Provide two blocking modes:
  - Strict Mode → cannot turn off the block unless app is uninstalled
  - Normal Mode → block can be stopped with passcode entry
- [ ] Add timer with countdown + stop button (stop available only in Normal Mode with passcode)
- [ ] Include default schedules (allow users to customize and add schedules):
  - Study Mode → user-configured focus sessions
  - Pre-Sleep Mode → wind-down before bed
- [ ] For the schedules:
  - Set blocking time ranges
  - Choose which apps to block
  - Save multiple schedule profiles

### Step 4.2 – White Noise Player / Spotify

- [ ] Load white noise tracks from app assets
- [ ] Provide standard playback controls: play / pause / next / previous
- [ ] User can configure playback duration (with loop playback) (e.g., 30–60 minutes)
- [ ] Allow navigation to a recommended Spotify playlist list inside the app
- [ ] Provide option to open Spotify directly so the user can play their own playlist

---

## 🧠 Phase 5: AI Integration Pipeline (Stub MVP)

### Step 5.1 – Image Validation API (Stub)

- [ ] Build `AIValidationService` class with async stubbed response
  ```dart
  Future<bool> validateMirrorSelfie(File file);
  Future<bool> validateWaterGlass(File file);
  ```
- [ ] Simulate 1–2s latency with `Future.delayed` and random success
- [ ] Log all image submissions for future model training (if needed)

### Step 5.2 – Affirmation Generator (Stub)

- [ ] Hardcode 10–20 motivational sentence templates
- [ ] Select 3 random on wake-up:
  ```
  "Today is your day!"
  "You are stronger than your excuses."
  "Discipline beats motivation."
  ```
- [ ] (Future) Connect to OpenAI GPT endpoint or local model

### Step 5.3 – Voice Validation Logic

- [ ] Use `speech_to_text` to transcribe user voice
- [ ] Compare transcript to original sentence with:
  - Token count
  - Levenshtein distance or cosine similarity
- [ ] Return `true` if match ≥ 70%

---

## 🧪 Phase 6: Testing Strategy

### Step 6.1 – Unit Tests

- [ ] Test mission logic (e.g., `Mission.complete()`)
- [ ] Test shake counter logic
- [ ] Test affirmation match algorithm

### Step 6.2 – Widget Tests

- [ ] Test AlarmScreen UI & mission UI flow
- [ ] Simulate shake + complete task
- [ ] Simulate voice + transcript match

### Step 6.3 – Integration Tests

- [ ] Test full alarm lifecycle: schedule → trigger → task → dismiss
- [ ] Ensure no crash when app is backgrounded or resumed during mission

---

## 🎁 Phase 7: Settings, Branding, Release

### Step 7.1 – User Preferences

- [ ] Add settings screen:
  - Enable/disable snooze
  - Choose mission types
  - Enable pre-sleep mode time
- [ ] Use `shared_preferences` to persist user choices

### Step 7.2 – Branding

- [ ] Add WillUp logo and launch screen
- [ ] Create app icon using `flutter_launcher_icons`
- [ ] Apply minimal, bright theme (white/yellow/blue)

### Step 7.3 – MVP Release

- [ ] Build signed APK / iOS archive
- [ ] Submit to internal testing (TestFlight + Google Play Console)
- [ ] Collect user feedback and crash logs

---

## 🔮 Future Scope (Beyond MVP)

- Spotify integration for wake-up music
- Social leaderboard / streak system
- Habit tracking dashboard
- AI-trained mirror selfie classifier
- Custom user-created tasks & challenges

---

## 📌 Notes for Claude

- You are helping develop a Flutter app called **WillUp**
- All image and audio validation is stubbed for MVP but will eventually use AI
- Use mission-based logic to control alarm flow: alarm rings → task required → task validated → alarm stops
- Prioritize modular code and testable architecture
- Output responses in markdown or Flutter code blocks where needed
