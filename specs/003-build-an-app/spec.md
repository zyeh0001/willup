# Feature Specification: App Blocker for Modes

**Feature Branch**: `003-build-an-app`  
**Created**: 2025-10-17  
**Status**: Draft  
**Input**: User description: "Build an App Blocker feature inside the Modes section. When editing a Mode, users see an \"App Blocker\" row with a toggle; tapping it opens a selection page to choose Apps and Websites to block. That page shows a back arrow, a search bar, and two categories-Apps (lists all installed apps) and Websites (prepopulated with social sites like Facebook, Instagram, Twitter/X, YouTube, etc.). A Save button at the bottom stores the choices per mode. When the toggle is enabled and that mode starts (via Quick Start or a schedule), attempts to open any blocked target are soft-blocked: for apps, intercept launch, return to Home, and immediately show the running Mode Session page; for websites, intercept browser launch/navigation and show the same Mode Session page. The block must still trigger in Split-Screen and floating (Pop-Up View) contexts. On first launch (or first time enabling App Blocker), guide users through a permission grant session to obtain all permissions required for blocking."

## Execution Flow (main)

1. User edits an existing Mode (or creates a new one) and sees an App Blocker row with a toggle.
2. Enabling the toggle for the first time initiates a guided permission flow so the system can monitor apps and websites.
3. User taps the row to open the App Blocker selection screen, browses or searches the Apps and Websites lists, and selects targets to block.
4. User taps Save; selections are stored with the Mode and the toggle remains on.
5. When the Mode starts via Quick Start or a scheduled activation, the system monitors app launches and browser navigation for matches against the blocked list.
6. If a blocked app or website is attempted (including split-screen or pop-up launch), the user is returned to Home and the active Mode Session page is surfaced as a reminder.
7. When the Mode ends or the toggle is disabled, monitoring stops until the next eligible session.

---

## ⚡ Quick Guidelines

- Keep the experience consistent with the existing Modes editing patterns (row, toggle, detail page, Save).
- Reinforce focus with soft blocks that nudge users back to the Mode Session rather than hard enforcement.
- Ensure messaging around permissions and blocked content is transparent to maintain user trust.

### Section Requirements

- Cover Mode edit UI updates, selection interface behavior, saved state expectations, blocking behavior, and permission onboarding.
- Exclude low-level implementation details (e.g., OS-specific APIs) while flagging any dependencies or uncertainties.

### For AI Generation

1. Capture assumptions about supported platforms and launcher/browser coverage to avoid hidden technical gaps.
2. Flag any user-facing copy or visual assets that need definition during design.
3. Document open questions about extensibility (e.g., custom websites) so product can prioritize clarifications.

---

## Clarifications

### Session 2025-10-17

- Q: Which browser contexts must the App Blocker intercept when blocking websites? -> A: Cover all browsers plus in-app webviews and custom tabs.
- Q: How should users manage the Websites list when configuring App Blocker? -> A: Add websites, select via checkboxes.
- Q: Which permissions must the App Blocker obtain during the onboarding flow? -> A: Usage Access, Notification Listener, Accessibility Service.
- Q: If two Modes overlap and both have App Blocker enabled, how should conflicts be resolved? -> A: Prevent overlaps; prompt user.

---

## User Scenarios & Testing _(mandatory)_

### Primary User Story

As a focus-seeking user, I want to enable App Blocker on my evening Deep Work Mode, choose distracting apps and social websites to block, and know that if I try to open them the system nudges me back into the session so I stay on task.

### Acceptance Scenarios

1. **Given** a Mode with App Blocker enabled and Instagram selected, **When** the Mode starts and the user launches Instagram, **Then** the app launch is interrupted, the device returns to Home, and the active Mode Session page becomes visible.
2. **Given** a Mode with App Blocker enabled and Facebook.com selected, **When** the user opens their browser during the Mode and navigates to Facebook, **Then** the navigation is stopped and the Mode Session page appears instead of the site.
3. **Given** a user enabling App Blocker for the first time, **When** the toggle is turned on, **Then** the user is guided through the required permission steps before being allowed to save blocked targets.

### Edge Cases

- What happens when the user attempts to open a blocked app via split-screen or pop-up launch while the Mode is active?
- How does the system behave if permissions required for blocking are partially granted or revoked mid-session?
- Overlapping Modes with App Blocker must be prevented by prompting the user to resolve scheduling conflicts.
- If a mode is active, user can't use quick start to start the other mode.

## Requirements _(mandatory)_

### Functional Requirements

- **FR-001**: The Mode edit screen MUST present an App Blocker row with a toggle that reflects the Mode's stored state.
- **FR-002**: Tapping the App Blocker row MUST open a selection screen with back navigation, a search input, an Apps list (covering all installed apps), and a Websites list seeded with major social platforms.
- **FR-003**: Users MUST be able to select multiple apps and websites, view their selections, and persist them per Mode when tapping Save.
- **FR-004**: When App Blocker is enabled and the Mode is active, attempts to open any selected app MUST result in the launch being aborted, the user being redirected to Home, and the active Mode Session page being displayed immediately.
- **FR-005**: When App Blocker is enabled and the Mode is active, attempts to access any selected website through any browser or in-app webview (including custom tabs) MUST be intercepted so that the Mode Session page is shown instead of the page.
- **FR-006**: The blocking behavior MUST function for split-screen and pop-up view launches so users cannot bypass the Mode in multi-window contexts.
- **FR-007**: The first time a user enables App Blocker (or when required permissions are missing), the system MUST guide them through a permission grant flow before saving selections.
- **FR-008**: The system MUST store and respect blocked selections separately for each Mode so that enabling App Blocker on one Mode does not affect others.
- **FR-009**: Users MUST receive clear feedback if any required permission (Usage Access, Notification Listener, Accessibility Service) is denied, including how to retry the onboarding.
- **FR-010**: Users MUST be able to add new websites via a text input and toggle any default or custom sites with individual checkboxes when selecting what to block.
- **FR-011**: The system MUST detect overlapping Modes with App Blocker enabled and prompt the user to resolve the conflict instead of running them simultaneously.

### Key Entities _(include if feature involves data)_

- **Mode**: Represents a user-defined routine or focus session, storing settings such as schedule, Quick Start availability, and the App Blocker configuration.
- **BlockedTarget**: Contains metadata for either an installed app or a website domain selected for blocking within a Mode, including display name, identifier, and category.
- **PermissionSession**: Tracks the state of required permissions for App Blocker, including whether guidance was completed and if re-prompting is necessary.

---

## Review & Acceptance Checklist

_GATE: Automated checks run during main() execution_

### Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

### Requirement Completeness

- [ ] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Scope is clearly bounded
- [ ] Dependencies and assumptions identified

---

## Execution Status

_Updated by main() during processing_

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [ ] Review checklist passed

---
