# Add Bottom Navigation with Alarms Home

## Why
Currently, WillUp uses a temporary `HomeScreen` landing page that displays feature cards for navigating to Alarms, Modes, Missions, and Settings. This creates an extra navigation step and doesn't align with the MVP vision where Alarms is the primary feature. Users should land directly on the Alarms page with quick access to Modes and Settings via bottom navigation, eliminating the need for the intermediate home screen.

## What Changes
- **Remove** the temporary `HomeScreen` landing page and associated route (`/`)
- **Change initial route** from `/` to `/alarms` to make Alarms the default home page
- **Add bottom navigation bar** to Alarms, Modes, and Settings pages with three tabs:
  1. **Alarms** tab (alarm icon) - Mission-based alarm management
  2. **Modes** tab (tune/settings icon) - Pre-sleep, Focus, and custom modes
  3. **Settings** tab (settings icon) - App preferences and configuration
- **Update router configuration** to use `StatefulShellRoute` for bottom navigation persistence across tabs
- **Remove back buttons** from Alarms, Modes, and Settings pages (these are now top-level navigation pages)
- **Redirect all `context.go('/')` calls** to `context.go('/alarms')` throughout the codebase (10 locations found)
- **Preserve existing navigation flows** for mission execution, alarm ringing, and mode sessions (no bottom nav on these screens)
- **Migrate full-screen permission banner** from HomeScreen to AlarmsPage using modular design:
  - Extract permission logic into `FullScreenPermissionService` (core service, no UI dependencies)
  - Create Riverpod provider for reactive permission state
  - Extract banner widget to shared location for reusability
  - Design for easy migration to future onboarding flow

## Impact

**Affected Specs:**
- `navigation` (NEW) - Add bottom navigation specification
- Any references to HomeScreen in documentation or contracts will need updating

**Affected Code:**
- [lib/app/router.dart](lib/app/router.dart) - Change initial route, add StatefulShellRoute for bottom nav
- [lib/shared/widgets/home_screen.dart](lib/shared/widgets/home_screen.dart) - Remove file (no longer needed)
- [lib/features/alarm/presentation/alarms_page.dart](lib/features/alarm/presentation/alarms_page.dart):130 - Remove back button, integrate permission banner
- [lib/features/modes/presentation/modes_page.dart](lib/features/modes/presentation/modes_page.dart):453 - Remove default back button (ModesPage has no explicit leading widget)
- [lib/features/settings/settings_screen.dart](lib/features/settings/settings_screen.dart):14 - Remove back button
- [lib/main.dart](lib/main.dart) - No changes needed (already uses `router.dart`)

**New Files Created (Modular Permission System):**
- [lib/core/services/full_screen_permission_service.dart](lib/core/services/full_screen_permission_service.dart) - Service + Riverpod provider
- [lib/shared/widgets/full_screen_permission_banner.dart](lib/shared/widgets/full_screen_permission_banner.dart) - Reusable banner widget

**Files with `context.go('/')` that need redirection to `/alarms`:**
- [lib/features/missions/presentation/missions_page.dart](lib/features/missions/presentation/missions_page.dart):55
- [lib/features/alarm/presentation/alarm_ringing_screen.dart](lib/features/alarm/presentation/alarm_ringing_screen.dart):151, 230, 292
- [lib/features/missions/presentation/mission_success_screen.dart](lib/features/missions/presentation/mission_success_screen.dart):70
- [lib/features/modes/presentation/mode_session_screen.dart](lib/features/modes/presentation/mode_session_screen.dart):142, 154, 158
- [specs/001-alarm-missions-phase/tasks.md](specs/001-alarm-missions-phase/tasks.md):284 (documentation)
- [specs/001-alarm-missions-phase/contracts/navigation_contract.md](specs/001-alarm-missions-phase/contracts/navigation_contract.md):118 (documentation)

**Breaking Changes:**
- None - This is an internal navigation change that doesn't affect mission flows, alarm scheduling, or mode functionality

**User Experience Changes:**
- Users land directly on Alarms page instead of feature selection screen
- Faster access to primary features (one tap instead of two)
- Persistent bottom navigation for quick switching between Alarms, Modes, and Settings
- Mission execution, alarm ringing, and mode session screens remain full-screen without bottom nav (existing behavior)
