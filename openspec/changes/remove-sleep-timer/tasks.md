## 1. Relocate Shared Services (CRITICAL - DO THIS FIRST)

The `MediaControllerService` is in sleep_timer but is used by Modes feature for external music control. Must relocate before deleting sleep_timer.

- [x] 1.1 Move `lib/features/sleep_timer/services/media_controller_service.dart` to `lib/core/services/media_controller_service.dart`
- [x] 1.2 Update import in `lib/features/modes/domain/mode_session_controller.dart` (line 17)
- [x] 1.3 Update import in `test/features/modes/integration/mode_external_music_stop_test.dart` (line 6)
- [x] 1.4 Regenerate mocks: `flutter pub run build_runner build --delete-conflicting-outputs`

## 2. Remove Sleep Timer Feature Code

- [x] 2.1 Delete `lib/features/sleep_timer/` directory (remaining 10 dart files after relocation)
- [x] 2.2 Delete `test/features/sleep_timer/` directory (3 test files)
- [x] 2.3 Remove sleep timer imports from `lib/main.dart`:
  - Remove `import 'package:willup/features/sleep_timer/services/sleep_timer_notification_service.dart';`
  - Remove `import 'package:willup/features/sleep_timer/providers/sleep_timer_provider.dart';`
- [x] 2.4 Remove sleep timer logic from `lib/main.dart`:
  - Remove `_sleepTimerNotificationRegistered` field
  - Remove `_registerSleepTimerNotificationRouting()` method and call
  - Remove `_restoreSleepTimer()` method and call

## 3. Update Navigation

- [x] 3.1 Remove Branch 3 (sleep-timer route) from `lib/app/router.dart`
- [x] 3.2 Update branch indices in router comments (Modes becomes Branch 3, Settings becomes Branch 4)
- [x] 3.3 Remove sleep timer nav item from `lib/app/widgets/scaffold_with_nav_bar.dart` (line 92-95)
- [x] 3.4 Update navigation bar comment to reflect 4 tabs (line 9)

## 4. Clean Up Cross-Feature References (Comments Only)

Note: `mode_session_controller.dart` import is handled in task 1.2 (relocation)

These are documentation comments referencing sleep timer as pattern examples - safe to update:

- [x] 4.1 Update comment on line 596 in `lib/features/modes/presentation/mode_setting_screen.dart`
- [x] 4.2 Update comment on line 859 in `lib/features/modes/presentation/mode_setting_screen.dart`
- [x] 4.3 Update comment on line 29 in `lib/shared/widgets/sound_picker_modal.dart`

## 5. Remove Android Platform Code

Sleep timer has dedicated Android native components that must be removed.

**Files to DELETE:**
- [x] 5.1 Delete `android/app/src/main/kotlin/com/example/willup/SleepTimerCompletionReceiver.kt`
- [x] 5.2 Delete `android/app/src/main/kotlin/com/example/willup/SleepTimerWhiteNoiseChannel.kt`
- [x] 5.3 Delete `android/app/src/main/kotlin/com/example/willup/SleepTimerWhiteNoiseService.kt`
- [x] 5.4 Delete `android/app/src/main/kotlin/com/example/willup/SleepTimerBackgroundScheduler.kt`

**Files to KEEP (shared with Modes):**
- `MediaControllerChannel.kt` - Used by Modes for external music stop
- `NotificationListenerService.kt` - Used by MediaControllerChannel for media control

**AndroidManifest.xml cleanup:**
- [x] 5.5 Remove `SleepTimerCompletionReceiver` declaration (lines 150-154)
- [x] 5.6 Remove `SleepTimerWhiteNoiseService` declaration (lines 156-161)
- [x] 5.7 Update `NotificationListenerService` label from "WillUp Sleep Timer" to "WillUp Media Control" (line 126)

**MainActivity.kt cleanup:**
- [x] 5.8 Remove `SleepTimerBackgroundScheduler` channel setup (lines 186-190)
- [x] 5.9 Remove `SleepTimerWhiteNoiseChannel` channel setup (lines 193-197)

## 6. Update Dependencies

- [x] 6.1 Remove `lottie: ^3.1.0` from `pubspec.yaml` (line 78) - only used by sleep timer
- [x] 6.2 Run `flutter pub get` to update dependencies

## 7. Update Documentation

- [x] 7.1 Update `CLAUDE.md` to remove sleep timer references

## 8. Verification

- [x] 8.1 Run `flutter analyze` to check for any remaining references or errors
- [x] 8.2 Run `flutter test` to verify no broken tests (pre-existing timeout failures only, no sleep timer related issues)
- [ ] 8.3 Build Android app: `flutter build apk --debug` to verify no compilation errors
- [ ] 8.4 Run app to verify navigation works with 4 tabs
