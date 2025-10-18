# Quickstart - App Blocker for Modes

1. **Install dependencies**
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```
2. **Run analyzer and tests to confirm clean baseline**
   ```bash
   flutter analyze
   flutter test
   ```
3. **Launch the app on an Android 13+ device or emulator**
   ```bash
   flutter run -d <android_device_id>
   ```
4. **Enable App Blocker in a Mode**
   - Navigate to Modes > choose an existing Mode > tap the App Blocker row.
   - Turn on the toggle and follow the guided permission flow (Usage Access, Notification Listener, Accessibility).
   - Use the search bar to add at least one app and one website (custom domains accepted via text input).
   - Tap Save and return to the Mode list.
5. **Trigger a Mode session**
   - Start the Mode via Quick Start or wait for a scheduled start.
   - Attempt to launch one of the blocked apps. Confirm the system returns to Home and immediately surfaces the Mode Session screen.
   - Open Chrome (or another browser) and navigate to a blocked website URL; verify navigation is interrupted and the Mode Session screen appears.
6. **Validate split-screen and pop-up contexts**
   - Enable split-screen or pop-up view with a blocked app and confirm the block still fires with the Mode Session overlay.
7. **Review block logs (optional)**
   - Inspect `BlockAttemptLog` entries via debug logging or dev tools to ensure surface/type metadata is captured.
8. **Exit the Mode**
   - Stop the session and re-open the Mode editor to ensure selections persisted with the toggle on.
