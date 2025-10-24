# Quickstart — Validating White Noise Session Playback

## 1. Environment Prep
1. `flutter pub get`
2. `dart run build_runner build --delete-conflicting-outputs`

## 2. Automated Tests (TDD)
1. `flutter test test/features/modes/domain/white_noise_playback_controller_test.dart`
2. `flutter test test/features/modes/presentation/white_noise_control_card_test.dart`
3. `flutter test test/features/modes/integration/mode_session_white_noise_test.dart`

## 3. Manual Session Verification
1. Launch the app: `flutter run -d <device>`
2. From Modes page, ensure a Mode has White Noise enabled with a default sound.
3. Start the Mode (Quick Start). Confirm:
   - White noise auto-plays and card shows Pause button.
   - Tapping Pause silences audio and swaps to Play.
   - Tapping the card (not the button) opens the sound picker; choose a different sound and verify it switches immediately but reverts to default in the next session.
4. Background the app for ~10 seconds and return. Audio should still play (unless manually paused) and UI should reflect the correct state.
5. Stop the session. Audio must stop instantly and remain silent on the home screen.

## 4. Regression Checklist
- Start a session with White Noise disabled → card shows Play button, manual tap starts audio.
- Toggle White Noise off from Mode settings mid-session → playback stops and controls show Disabled.
- Run through strict mode scenario to confirm stop restrictions don’t affect audio controls.

## Validation Log
- 2025-10-24: `flutter test` — domain/widget/integration suites for white noise plus placeholder regression suite (PASS).
- Manual session verification pending on-device run.
