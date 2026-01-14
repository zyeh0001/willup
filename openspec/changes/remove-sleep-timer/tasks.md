## 1. Relocate Shared Services (CRITICAL - DO THIS FIRST)

The `MediaControllerService` is in sleep_timer but is used by Modes feature for external music control. Must relocate before deleting sleep_timer.

- [ ] 1.1 Move `lib/features/sleep_timer/services/media_controller_service.dart` to `lib/core/services/media_controller_service.dart`
- [ ] 1.2 Update import in `lib/features/modes/domain/mode_session_controller.dart` (line 17)
- [ ] 1.3 Update import in `test/features/modes/integration/mode_external_music_stop_test.dart` (line 6)
- [ ] 1.4 Regenerate mocks: `flutter pub run build_runner build --delete-conflicting-outputs`

## 2. Remove Sleep Timer Feature Code

- [ ] 2.1 Delete `lib/features/sleep_timer/` directory (remaining 10 dart files after relocation)
- [ ] 2.2 Delete `test/features/sleep_timer/` directory (3 test files)
- [ ] 2.3 Remove sleep timer imports from `lib/main.dart`:
  - Remove `import 'package:willup/features/sleep_timer/services/sleep_timer_notification_service.dart';`
  - Remove `import 'package:willup/features/sleep_timer/providers/sleep_timer_provider.dart';`
- [ ] 2.4 Remove sleep timer logic from `lib/main.dart`:
  - Remove `_sleepTimerNotificationRegistered` field
  - Remove `_registerSleepTimerNotificationRouting()` method and call
  - Remove `_restoreSleepTimer()` method and call

## 3. Update Navigation

- [ ] 3.1 Remove Branch 3 (sleep-timer route) from `lib/app/router.dart`
- [ ] 3.2 Update branch indices in router comments (Modes becomes Branch 3, Settings becomes Branch 4)
- [ ] 3.3 Remove sleep timer nav item from `lib/app/widgets/scaffold_with_nav_bar.dart` (line 92-95)
- [ ] 3.4 Update navigation bar comment to reflect 4 tabs (line 9)

## 4. Clean Up Cross-Feature References (Comments Only)

Note: `mode_session_controller.dart` import is handled in task 1.2 (relocation)

These are documentation comments referencing sleep timer as pattern examples - safe to update:

- [ ] 4.1 Update comment on line 596 in `lib/features/modes/presentation/mode_setting_screen.dart`
- [ ] 4.2 Update comment on line 859 in `lib/features/modes/presentation/mode_setting_screen.dart`
- [ ] 4.3 Update comment on line 29 in `lib/shared/widgets/sound_picker_modal.dart`

## 5. Update Dependencies

- [ ] 5.1 Remove `lottie: ^3.1.0` from `pubspec.yaml` (line 78) - only used by sleep timer
- [ ] 5.2 Run `flutter pub get` to update dependencies

## 6. Update Documentation

- [ ] 6.1 Update `CLAUDE.md` to remove sleep timer references

## 7. Verification

- [ ] 7.1 Run `flutter analyze` to check for any remaining references or errors
- [ ] 7.2 Run `flutter test` to verify no broken tests
- [ ] 7.3 Build and run app to verify navigation works with 4 tabs
