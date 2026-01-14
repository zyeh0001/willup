## Why

The Sleep Timer feature is now redundant. Its core functionality—playing white noise or external music on a countdown timer that automatically stops audio upon completion—has been fully integrated into the Modes feature. Users can achieve the same outcome by creating a Sleep mode with timer-only duration and white noise/external music audio settings. Removing the standalone Sleep Timer simplifies the app's navigation, reduces maintenance burden, and eliminates user confusion about when to use Sleep Timer vs. Sleep Mode.

## What Changes

- **BREAKING**: Remove the Sleep Timer tab from bottom navigation (reduces from 5 to 4 tabs)
- **Relocate `MediaControllerService`**: Move from `sleep_timer/services/` to `core/services/` since it's used by Modes feature for external music control
- Remove all Sleep Timer code: presentation, domain, providers, and services (except relocated MediaControllerService)
- Remove Sleep Timer tests
- Archive sleep-timer and sleep-timer-core specs (mark as REMOVED)
- Update navigation spec to reflect 4-tab layout: Alarms, Missions, Modes, Settings

## Impact

- **Affected specs:**
  - `sleep-timer` - REMOVED entirely
  - `sleep-timer-core` - REMOVED entirely
  - `navigation` - MODIFIED to remove sleep timer tab

- **Affected code:**
  - `lib/features/sleep_timer/services/media_controller_service.dart` - **RELOCATE** to `lib/core/services/` (used by Modes)
  - `lib/features/sleep_timer/` - Delete remaining directory (10 files after relocation)
  - `lib/app/router.dart` - Remove sleep timer route (Branch 3)
  - `lib/app/widgets/scaffold_with_nav_bar.dart` - Remove sleep timer nav item
  - `lib/main.dart` - Remove sleep timer imports, initialization, notification routing, and restore logic
  - `lib/features/modes/domain/mode_session_controller.dart` - Update import path for MediaControllerService
  - `test/features/modes/integration/mode_external_music_stop_test.dart` - Update import path for MediaControllerService
  - `test/features/sleep_timer/` - Delete entire directory (3 test files)
  - `pubspec.yaml` - Remove lottie dependency if only used by sleep timer

- **User-facing changes:**
  - Sleep Timer tab removed from bottom navigation
  - Users should use Sleep Mode (Modes feature) for timed white noise/external music playback
