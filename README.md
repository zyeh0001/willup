# WillUp

WillUp is a Flutter application that blends mission-based alarms with focus modes.
This branch introduces an App Blocker for Modes that intercepts distracting apps
and websites while a mode session is active.

## Requirements

- Flutter 3.19+ (Dart 3.9 SDK)
- Android Studio or VS Code with Flutter tooling
- Android 13+ emulator or device for App Blocker validation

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
