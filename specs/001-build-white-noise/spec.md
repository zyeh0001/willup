# Feature Specification: White Noise Session Playback

**Feature Branch**: `001-build-white-noise`  
**Created**: 2025-10-24  
**Status**: Draft  
**Input**: User description:
> Build White Noise Feature  
>  
> Goal: Add a background white noise feature to Mode with automatic playback, in-session controls, and seamless background handling.  
>  
> User Stories & UX:  
> - When the user enables White Noise in Mode settings, playback should automatically start when the session begins.  
> - If White Noise is disabled, show the component in a paused state with a visible Play button.  
> - On the Mode Session page, keep the existing layout but replace the enable/disable icons (checked circle or cross circle) with Play/Pause buttons. The White Noise component supports Play (triangle) and Pause (parallel lines) controls during the session; users can tap to pause or resume playback.  
> - In the Mode Session page, users can tap the White Noise option card (not the Play/Pause button) to open a bottom sheet for selecting the white noise audio, reusing the same selection UI from the Edit Mode page.  
> - Playback should continue in the background and persist across app background/foreground transitions for the duration of the session.  
> - When the session ends or is manually stopped, white noise playback should stop automatically.  
>  
> Non-Goals:  
> - No layout redesign beyond replacing the enable/disable icons with Play/Pause controls in the existing White Noise component.  
>  
> Acceptance Criteria:  
> - White Noise automatically plays when enabled at session start.  
> - When disabled at session start, the White Noise card shows a Play button; users can manually start playback by tapping it.  
> - Play/Pause toggling works consistently during the session.  
> - Playback persists through app background/foreground transitions.  
> - Playback stops cleanly when the session ends or the user disables White Noise.

## Clarifications

### Session 2025-10-24
- Q: When a user opens the White Noise bottom sheet during a session and picks a different audio track, how should that choice affect future sessions for the same Mode? → A: Use the new selection only for the current session, then revert next time

## User Scenarios & Testing *(mandatory)*

### Primary User Story
Mode users who rely on ambient audio want the app to automatically provide continuous white noise throughout a focus session, while still giving them light-touch controls to pause, resume, or switch sounds without disrupting the broader session workflow.

### Acceptance Scenarios
1. **Given** White Noise is enabled inside Mode settings and a user starts a session, **When** the countdown begins, **Then** white noise begins playing automatically without extra taps.
2. **Given** White Noise is disabled for a mode, **When** the session screen loads, **Then** the White Noise card displays a Play button and stays silent until the user taps Play to begin playback.
3. **Given** white noise is currently playing during a session, **When** the user taps the Pause control on the card, **Then** playback pauses immediately and the control switches to Play.
4. **Given** white noise is playing, **When** the app is backgrounded and later reopened during the same session, **Then** playback continues uninterrupted and the card reflects the correct state.
5. **Given** a session ends naturally or the user manually stops it, **When** the session transitions to completion, **Then** all white noise playback stops and the next session starts from an idle state unless auto-play is re-triggered.

### Edge Cases
- If the user changes the selected white noise track mid-session via the bottom sheet, the newly chosen audio should begin immediately while preserving the current play/pause state.
- When a session-specific audio change is made, it applies only to the active session and the mode reverts to its saved default selection for the next run.
- When network or system audio focus temporarily interrupts playback, the component should surface the paused state and allow the user to resume once audio focus returns.
- If the user disables White Noise from settings while a session is active, playback stops and the card reverts to the disabled visual state without requiring a screen refresh.

## Requirements *(mandatory)*

### Functional Requirements
- **FR-001**: The system MUST auto-start white noise playback at session start whenever White Noise is enabled for that mode.
- **FR-002**: The system MUST show a Play button and keep audio muted at session start when White Noise is disabled, allowing users to manually start playback.
- **FR-003**: The Mode Session card MUST provide Play and Pause controls that toggle audio instantly while keeping the rest of the layout unchanged.
- **FR-004**: Tapping anywhere on the White Noise card other than the control buttons MUST open the existing white noise selection bottom sheet so users can switch sounds during a session.
- **FR-004a**: Session-time audio changes MUST apply only to the current session unless the user explicitly updates the Mode settings outside the session flow.
- **FR-005**: The app MUST maintain white noise playback—and accurate control state—while the app is backgrounded and foregrounded during an active session.
- **FR-006**: White noise playback MUST stop automatically when a session ends, is cancelled, or when White Noise is disabled mid-session.
- **FR-007**: The component MUST visually reflect the current state (playing, paused, disabled) so users always know whether white noise is active.
- **FR-008**: The feature MUST respect the existing white noise library and selections defined on the Edit Mode page without requiring additional setup.

### Key Entities
- **Mode Session**: Represents an in-progress focus session, tracks start/stop events, and dictates when white noise should auto-start or auto-stop.
- **White Noise Preference**: Stores whether white noise is enabled for a mode, which audio asset is selected, and the last known play/pause state to resume accurately.
- **White Noise Asset**: The selectable ambient audio files presented in the bottom sheet; each asset must be identifiable so the session can fetch and play the correct sound.

---

## Review & Acceptance Checklist
*GATE: Automated checks run during main() execution*

### Content Quality
- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

### Requirement Completeness
- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous  
- [x] Success criteria are measurable
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

---

## Execution Status
*Updated by main() during processing*

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [x] Review checklist passed

---
