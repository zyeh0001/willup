# WillUp

WillUp is a Flutter application that blends mission-based alarms with focus modes.
This branch introduces an App Blocker for Modes that intercepts distracting apps
and websites while a mode session is active.

## Requirements

- Flutter 3.19+ (Dart 3.9 SDK)
- Android Studio (includes Android SDK)
- Android device (Android 13+ recommended)

## First-Time Setup

### 1. Install Flutter
Download and install Flutter from https://flutter.dev/docs/get-started/install and follow the setup guide for your OS.

### 2. Install Android Studio
Download and install Android Studio from https://developer.android.com/studio.

On first launch, let it install the Android SDK automatically. Then:
1. Open **More Actions → SDK Manager**
2. Under the **SDK Tools** tab, check **Android SDK Command-line Tools (latest)**
3. Click **Apply → OK** and wait for the install to finish

### 3. Accept Flutter licenses
```bash
flutter doctor --android-licenses
```
Type `y` and press Enter for each prompt.

### 4. Enable Developer Mode on your Android phone
1. Go to **Settings → About Phone**
2. Tap **Build Number** 7 times until you see "You are now a developer!"
   - Samsung: Settings → About Phone → Software Information → Build Number
   - Xiaomi: Settings → About Phone → MIUI Version
3. Go to **Settings → Developer Options**
4. Enable **USB Debugging**

### 5. Connect your phone
1. Plug your phone in via USB
2. Accept the **"Allow USB Debugging?"** prompt on your phone
3. Check **"Always allow from this computer"** and tap OK

### 6. Verify setup
```bash
flutter doctor       # all Android items should be green
flutter devices      # your phone should appear in the list
```

### 7. Install dependencies and run
```bash
flutter pub get
flutter run
```

## Project Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

## App Blocker Setup & Permissions

1. Build and install the app on an Android device (13+ recommended).
2. Navigate to **Modes → edit a Mode → App Blocker**.
3. Enable the toggle; the guided permission flow will launch.
4. Grant permissions in this order when prompted:
   - **Usage Access** – allows WillUp to detect the foreground app.
   - **Notification Listener** – captures navigation events from browsers.
   - **Accessibility Service** – intercepts app launches (split-screen & pop-up included).
5. Select the apps and websites to block, then tap **Save**.
6. Start the Mode via Quick Start or a schedule. Attempts to launch blocked targets
   will return the user to the home screen and surface the active Mode Session screen.

> Tip: If a permission is later revoked, the App Blocker toggle will surface
> the onboarding flow again so users can re-authorize required access.

## Running Tests

- Unit and widget tests:

  ```bash
  flutter test
  ```

- Focused test files:

  ```bash
  flutter test test/features/modes/app_blocker/unit/app_blocker_session_manager_test.dart
  flutter test test/features/modes/app_blocker/widget/permission_onboarding_flow_test.dart
  ```

## Repository Structure

```
lib/
├── app/                    # Routing and theming
├── core/                   # Cross-cutting services (method channels, etc.)
├── features/
│   ├── alarm/
│   ├── modes/              # Mode domain, data, and presentation
│   │   ├── data/           # Repositories & persistence
│   │   ├── domain/         # Entities, session manager, coordinator
│   │   └── presentation/   # UI screens & controllers
└── shared/                 # Shared UI widgets
```

For detailed specifications and planning artifacts, see `specs/003-build-an-app/`.
