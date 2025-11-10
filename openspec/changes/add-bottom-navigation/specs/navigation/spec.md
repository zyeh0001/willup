# Navigation Specification - Bottom Navigation

## ADDED Requirements

### Requirement: Bottom Navigation Bar
The application SHALL provide a bottom navigation bar on primary feature pages (Alarms, Modes, Settings) to enable quick navigation between these core features.

#### Scenario: User taps Alarms tab
- **WHEN** the user taps the Alarms tab in the bottom navigation bar
- **THEN** the app displays the Alarms page
- **AND** the Alarms tab is visually highlighted as active

#### Scenario: User taps Modes tab
- **WHEN** the user taps the Modes tab in the bottom navigation bar
- **THEN** the app displays the Modes page
- **AND** the Modes tab is visually highlighted as active

#### Scenario: User taps Settings tab
- **WHEN** the user taps the Settings tab in the bottom navigation bar
- **THEN** the app displays the Settings page
- **AND** the Settings tab is visually highlighted as active

#### Scenario: Bottom navigation persists across tab switches
- **WHEN** the user switches between Alarms, Modes, and Settings tabs
- **THEN** the bottom navigation bar remains visible and maintains state
- **AND** each page's scroll position and UI state is preserved when returning to a previously visited tab

### Requirement: Bottom Navigation Visibility
The bottom navigation bar SHALL only be visible on primary feature pages (Alarms, Modes, Settings) and SHALL be hidden on full-screen flows.

#### Scenario: Bottom navigation visible on primary pages
- **WHEN** the user is on the Alarms, Modes, or Settings page
- **THEN** the bottom navigation bar is visible at the bottom of the screen

#### Scenario: Bottom navigation hidden during mission execution
- **WHEN** the user navigates to mission execution screens (preview or real alarm mode)
- **THEN** the bottom navigation bar is hidden
- **AND** the screen displays in full-screen mode

#### Scenario: Bottom navigation hidden during alarm ringing
- **WHEN** the alarm triggers and displays the alarm ringing screen
- **THEN** the bottom navigation bar is hidden
- **AND** the screen displays in full-screen mode with wake lock

#### Scenario: Bottom navigation hidden during mode session
- **WHEN** the user enters a mode session (scheduled or quick start)
- **THEN** the bottom navigation bar is hidden
- **AND** the in-mode screen displays in full-screen mode

#### Scenario: Bottom navigation hidden on detail/edit screens
- **WHEN** the user navigates to Create/Edit Alarm or Create/Edit Mode screens
- **THEN** the bottom navigation bar is hidden
- **AND** the standard app bar with back button is displayed

### Requirement: Initial Route Configuration
The application SHALL use the Alarms page as the initial landing screen when the app launches.

#### Scenario: App launches for the first time
- **WHEN** the user launches the app for the first time
- **THEN** the app displays the Alarms page
- **AND** the Alarms tab in the bottom navigation bar is highlighted as active

#### Scenario: App launches from background
- **WHEN** the user returns to the app from the background without a deep link
- **THEN** the app displays the last active tab (Alarms, Modes, or Settings)
- **AND** the appropriate tab in the bottom navigation bar is highlighted

#### Scenario: App launches from alarm notification
- **WHEN** the user taps an alarm notification
- **THEN** the app navigates directly to the alarm ringing screen
- **AND** the bottom navigation bar is hidden

#### Scenario: App launches from mode notification
- **WHEN** the user taps a scheduled mode notification
- **THEN** the app navigates directly to the mode session screen
- **AND** the bottom navigation bar is hidden

### Requirement: Bottom Navigation Design
The bottom navigation bar SHALL follow a clean, minimal design aesthetic with dark theme and three equally-sized tabs, using theme colors consistently.

#### Scenario: Bottom navigation displays three tabs
- **WHEN** the bottom navigation bar is visible
- **THEN** it displays exactly three tabs: Alarms, Modes, and Settings
- **AND** each tab shows an icon and label below it (vertical layout)

#### Scenario: Clean minimal styling
- **WHEN** the bottom navigation bar is rendered
- **THEN** it uses theme.scaffoldBackgroundColor for background (consistent with dark theme)
- **AND** it has zero elevation (flat design, no shadow)
- **AND** tabs use fixed positioning (BottomNavigationBarType.fixed)
- **AND** font size is 12 for both selected and unselected labels
- **AND** there is no background highlight or indicator behind active tab

#### Scenario: Theme color usage
- **WHEN** the bottom navigation bar is styled
- **THEN** active tab color uses theme.colorScheme.primary (no hardcoded colors)
- **AND** inactive tab color uses theme.colorScheme.onSurface.withOpacity(0.6) (theme-based muted color)
- **AND** background color uses theme.scaffoldBackgroundColor (consistent with app theme)
- **AND** all colors are derived from theme, not hardcoded values

#### Scenario: Active tab visual feedback
- **WHEN** a tab is active (currently displayed page)
- **THEN** the tab icon and label use theme.colorScheme.primary (bright accent from theme)
- **AND** inactive tabs use theme.colorScheme.onSurface with 60% opacity (theme-based muted)
- **AND** the visual distinction is purely through color (no indicators or backgrounds)

#### Scenario: Tab icons are semantically appropriate
- **WHEN** the bottom navigation bar is displayed
- **THEN** the Alarms tab uses the alarm icon (Icons.alarm) with label "Alarm"
- **AND** the Modes tab uses the tune/modes icon (Icons.tune) with label "Modes"
- **AND** the Settings tab uses the settings icon (Icons.settings) with label "Setting"

### Requirement: Permission Banner Integration
The full-screen permission banner SHALL be displayed on the Alarms page when permission is missing.

#### Scenario: Permission banner shows on Alarms page
- **WHEN** the user does not have full-screen alarm permission
- **AND** the user is viewing the Alarms page
- **THEN** a permission banner is displayed at the top of the alarms list
- **AND** tapping the banner opens the system permission settings

#### Scenario: Permission banner hidden after permission granted
- **WHEN** the user grants full-screen alarm permission
- **AND** returns to the Alarms page
- **THEN** the permission banner is no longer displayed

### Requirement: Top-Level Navigation Pages Have No Back Button
Primary navigation pages (Alarms, Modes, Settings) accessed via bottom navigation SHALL NOT display a back button in the app bar.

#### Scenario: Alarms page has no back button
- **WHEN** the user views the Alarms page via bottom navigation
- **THEN** the app bar displays the title "Alarms"
- **AND** the app bar does not display a back button or leading navigation icon

#### Scenario: Modes page has no back button
- **WHEN** the user views the Modes page via bottom navigation
- **THEN** the app bar displays the title "Modes"
- **AND** the app bar does not display a back button or leading navigation icon

#### Scenario: Settings page has no back button
- **WHEN** the user views the Settings page via bottom navigation
- **THEN** the app bar displays the title "Settings"
- **AND** the app bar does not display a back button or leading navigation icon

### Requirement: Home Route Redirects to Alarms
All navigation calls to the root route (`/`) SHALL redirect to the Alarms page (`/alarms`).

#### Scenario: Mission success navigates to Alarms
- **WHEN** a mission is successfully completed
- **AND** the user taps "Done" on the success screen
- **THEN** the app navigates to `/alarms` (not `/`)
- **AND** the Alarms tab in bottom navigation is highlighted

#### Scenario: Alarm dismissed navigates to Alarms
- **WHEN** an alarm is dismissed (with or without mission)
- **THEN** the app navigates to `/alarms` (not `/`)
- **AND** the Alarms tab in bottom navigation is highlighted

#### Scenario: Mode session ends navigates to Alarms
- **WHEN** a mode session completes or is stopped
- **THEN** the app navigates to `/alarms` (not `/`)
- **AND** the Alarms tab in bottom navigation is highlighted

## REMOVED Requirements

### Requirement: Home Screen Landing Page
**Reason**: The temporary HomeScreen with feature cards is being removed in favor of making Alarms the direct landing page with bottom navigation.

**Migration**:
- The `HomeScreen` widget and route (`/`) will be removed
- Initial route will change from `/` to `/alarms`
- Feature navigation will be handled by bottom navigation bar instead of feature cards
- Existing deep links to specific features (e.g., `/alarms`, `/modes`, `/settings`) remain unchanged

#### Scenario: Removed - Home screen with feature cards
- This scenario is removed as the home screen is being eliminated

#### Scenario: Removed - Navigation from home to features
- This scenario is removed as direct feature cards are being eliminated
