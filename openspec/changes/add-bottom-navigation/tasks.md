# Implementation Tasks: Add Bottom Navigation

## 1. Router Configuration Updates
- [ ] 1.1 Create `ScaffoldWithNavBar` widget that wraps Alarms, Modes, and Settings pages with bottom navigation bar
- [ ] 1.2 Update `createRouter` in [lib/app/router.dart](lib/app/router.dart) to use `StatefulShellRoute` for bottom navigation with three branches
- [ ] 1.3 Configure initial location to `/alarms` instead of `/`
- [ ] 1.4 Remove the root route (`'/'`) that points to `HomeScreen`
- [ ] 1.5 Ensure alarm ringing, mission execution, and mode session routes remain outside the `StatefulShellRoute` (no bottom nav)

## 2. Bottom Navigation Widget Implementation (Clean, Minimal Style)
**Design Reference:** Match the clean aesthetic from reference alarm app screenshot
**Important:** Use theme colors exclusively - NO hardcoded colors

- [ ] 2.1 Create `ScaffoldWithNavBar` widget with `BottomNavigationBar` containing three tabs
  - Use `BottomNavigationBarType.fixed` for stable icon positioning
  - Set `backgroundColor: Theme.of(context).scaffoldBackgroundColor` (theme-based, not hardcoded)
  - Set `elevation: 0` for flat design (no shadow)
  - Configure `selectedFontSize: 12` and `unselectedFontSize: 12`

- [ ] 2.2 Configure tab icons and labels:
  - **Alarms**: `Icons.alarm`, label: "Alarm"
  - **Modes**: `Icons.tune`, label: "Modes" (or consider `Icons.bedtime` / `Icons.dark_mode` for sleep theme)
  - **Settings**: `Icons.settings`, label: "Setting" (singular, matching reference style)

- [ ] 2.3 Apply theme-based color scheme (NO hardcoded colors):
  - Active tab: `theme.colorScheme.primary` (from theme, not hardcoded)
  - Inactive tabs: `theme.colorScheme.onSurface.withOpacity(0.6)` (theme-based muted, not Colors.grey)
  - Background: `theme.scaffoldBackgroundColor` (consistent with app theme)
  - Verify all colors use theme properties, no `Colors.black`, `Colors.grey`, etc.

- [ ] 2.4 Wire up navigation: onTap should use `context.go()` to navigate to tab routes
  - `/alarms`, `/modes`, `/settings`

## 3. Permission Banner Migration (Modular Design for Future Onboarding)
**Note:** This logic is temporary and will be moved to onboarding flow later. Keep it modular and decoupled.

- [ ] 3.1 Create `FullScreenPermissionService` in [lib/core/services/full_screen_permission_service.dart](lib/core/services/full_screen_permission_service.dart)
  - Encapsulate `MethodChannel('com.example.willup/alarm')` logic
  - Method: `Future<bool> checkFullScreenPermission()`
  - Method: `Future<void> requestFullScreenPermission()`
  - Stateless service class (no UI dependencies)
  - Easy to move to onboarding module later

- [ ] 3.2 Create `FullScreenPermissionProvider` Riverpod provider in [lib/core/services/full_screen_permission_service.dart](lib/core/services/full_screen_permission_service.dart)
  - Provider: `fullScreenPermissionServiceProvider` (singleton)
  - StateProvider: `hasFullScreenPermissionProvider` for reactive state
  - Allows any page to check/request this permission
  - Makes migration to onboarding straightforward

- [ ] 3.3 Extract `FullScreenPermissionBanner` widget to [lib/shared/widgets/full_screen_permission_banner.dart](lib/shared/widgets/full_screen_permission_banner.dart)
  - Move `_PermissionBanner` from HomeScreen to shared location
  - Rename to `FullScreenPermissionBanner` (public widget)
  - Make it reusable across any page
  - Takes callback parameter for permission request
  - No alarm-specific logic inside

- [ ] 3.4 Integrate permission banner into `AlarmsPage`
  - Watch `hasFullScreenPermissionProvider` in AlarmsPage build
  - Display `FullScreenPermissionBanner` at top of alarms list when permission missing
  - Position banner above existing permission setup screen or alarms list
  - Banner uses service to request permission when tapped
  - Can be easily removed when onboarding is ready

## 4. Remove Back Buttons from Top-Level Pages
- [ ] 4.1 Remove back button from `AlarmsPage` at [lib/features/alarm/presentation/alarms_page.dart](lib/features/alarm/presentation/alarms_page.dart):128-131
- [ ] 4.2 Remove back button from `SettingsScreen` at [lib/features/settings/settings_screen.dart](lib/features/settings/settings_screen.dart):12-15
- [ ] 4.3 Verify `ModesPage` app bar has no explicit `leading` widget (should use default behavior within StatefulShellRoute)

## 5. Redirect Home Routes to Alarms
- [ ] 5.1 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/missions/presentation/missions_page.dart](lib/features/missions/presentation/missions_page.dart):55
- [ ] 5.2 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/alarm/presentation/alarm_ringing_screen.dart](lib/features/alarm/presentation/alarm_ringing_screen.dart):151
- [ ] 5.3 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/alarm/presentation/alarm_ringing_screen.dart](lib/features/alarm/presentation/alarm_ringing_screen.dart):230
- [ ] 5.4 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/alarm/presentation/alarm_ringing_screen.dart](lib/features/alarm/presentation/alarm_ringing_screen.dart):292
- [ ] 5.5 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/missions/presentation/mission_success_screen.dart](lib/features/missions/presentation/mission_success_screen.dart):70
- [ ] 5.6 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/modes/presentation/mode_session_screen.dart](lib/features/modes/presentation/mode_session_screen.dart):142
- [ ] 5.7 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/modes/presentation/mode_session_screen.dart](lib/features/modes/presentation/mode_session_screen.dart):154
- [ ] 5.8 Update `context.go('/')` to `context.go('/alarms')` in [lib/features/modes/presentation/mode_session_screen.dart](lib/features/modes/presentation/mode_session_screen.dart):158

## 6. Remove Home Screen
- [ ] 6.1 Delete [lib/shared/widgets/home_screen.dart](lib/shared/widgets/home_screen.dart) file
- [ ] 6.2 Remove `HomeScreen` import from [lib/app/router.dart](lib/app/router.dart)
- [ ] 6.3 Verify no other files reference `HomeScreen` (run grep check)

## 7. Page Updates for Bottom Nav Context
- [ ] 7.1 Review `AlarmsPage` - ensure it works within `StatefulShellRoute` branch (after back button removal)
- [ ] 7.2 Review `ModesPage` - ensure it works within `StatefulShellRoute` branch
- [ ] 7.3 Review `SettingsScreen` - ensure it works within `StatefulShellRoute` branch (after back button removal)
- [ ] 7.4 Ensure each page has an AppBar with title only (no back button)

## 8. Testing and Validation
- [ ] 8.1 Test bottom navigation: tap each tab and verify correct page displays
- [ ] 8.2 Test tab state persistence: navigate away from tab and return, verify scroll position maintained
- [ ] 8.3 Test initial launch: verify app opens to Alarms page with Alarms tab highlighted
- [ ] 8.4 Test no back buttons: verify Alarms, Modes, and Settings pages have no back button in app bar
- [ ] 8.5 Test alarm ringing flow: verify bottom nav hidden on alarm ringing screen, navigates to /alarms on dismiss
- [ ] 8.6 Test mission execution flow: verify bottom nav hidden during mission execution (both preview and real mode)
- [ ] 8.7 Test mission success flow: verify "Done" button navigates to /alarms with Alarms tab highlighted
- [ ] 8.8 Test mode session flow: verify bottom nav hidden during mode session, navigates to /alarms on exit
- [ ] 8.9 Test Create/Edit Alarm flow: verify bottom nav hidden on detail screens, back button works to return to Alarms
- [ ] 8.10 Test Create/Edit Mode flow: verify bottom nav hidden on detail screens, back button works to return to Modes
- [ ] 8.11 Test permission banner: verify it appears on Alarms page when permission missing
- [ ] 8.12 Test navigation from notification: verify alarm/mode notifications navigate correctly without showing bottom nav

## 9. Documentation Updates
- [ ] 9.1 Update CLAUDE.md to reflect Alarms as home page and bottom navigation structure
- [ ] 9.2 Update [specs/001-alarm-missions-phase/tasks.md](specs/001-alarm-missions-phase/tasks.md):284 to reference `/alarms` instead of `/`
- [ ] 9.3 Update [specs/001-alarm-missions-phase/contracts/navigation_contract.md](specs/001-alarm-missions-phase/contracts/navigation_contract.md):118 to reference `/alarms` instead of `/`
- [ ] 9.4 Add bottom navigation usage notes to project documentation
