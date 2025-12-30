# Proposal: Add Sleep Timer Feature

**Change ID:** `add-sleep-timer`
**Status:** Proposed
**Created:** 2025-11-16

## Overview

Add a standalone sleep timer feature to WillUp that allows users to play music or white noise for a set duration before automatically stopping all audio playback. This is a new top-level feature alongside Alarms and Modes.

## User Story

As a WillUp user, I want to set a sleep timer that plays calming sounds (either WillUp's white noise or music from other apps like Spotify, YouTube, Netflix) and automatically stops all audio after a specified duration, so I can fall asleep without worrying about turning off my music manually.

## Goals

1. Provide a dedicated sleep timer feature accessible from the main navigation
2. Allow users to play WillUp white noise OR use external music apps
3. Automatically stop all audio (including external apps) when timer completes
4. Send notification when timer completes
5. Integrate seamlessly with existing navigation structure

## Non-Goals

- Sleep timer will NOT control external apps during execution (only stop them at completion)
- No app blocking functionality (that's for Modes)
- No Do Not Disturb integration (that's for Modes)
- No strict mode or session persistence (simpler than Modes)

## Scope

This change introduces one new capability:

### 1. Sleep Timer Core (`sleep-timer-core`)
- New feature module at `lib/features/sleep_timer/`
- Sleep timer page in bottom navigation (between Missions and Modes)
- **Music selection:** OptionCard radio buttons (WillUp white noise OR external music)
- **Duration configuration:** Tap rounded timer → modal with CupertinoTimerPicker
- **Visual design:** Rounded timer component + Lottie sleep animation + Play/Stop icon button
- **Single-page state management:** Idle ⟷ Active (no navigation, just UI state changes)
- **Timer execution:** Countdown display, circular progress animation, white noise playback
- **Auto-stop behavior:** Stops WillUp white noise + attempts to stop external media (Spotify/YouTube/etc.)
- **Completion notification:** Shows notification, returns to idle state
- **Code reuse:** Heavily leverages Modes feature patterns and shared widgets

## Dependencies

- **Navigation:** Update router to include sleep timer in bottom navigation
- **External Integrations:** Requires platform channel to stop external media playback (Android MediaController API / iOS MPRemoteCommandCenter)

## Implementation Approach

The sleep timer will be implemented as a new feature module following the existing feature-first architecture pattern, with **heavy code reuse from the Modes feature** to minimize implementation effort.

**Code Reuse Strategy:**
1. **From Modes:** Duration picker modal pattern (`CupertinoTimerPicker` in bottom sheet)
2. **From Modes:** `WhiteNoisePlaybackController` for audio playback
3. **From Modes:** Session state management pattern (idle ⟷ active)
4. **From Shared:** `OptionCard` widget for music selection (radio button style)
5. **From Shared:** `SoundPickerModal` for white noise sound selection

**Key Technical Decisions:**
1. **Single-page design:** Idle and active states on same page (no separate active screen)
2. **Visual design:** Rounded timer component + Lottie sleep animation + Play/Stop button
3. **External media control:** New platform channel for stopping Spotify/YouTube/etc.
4. **Riverpod state management:** Similar to `ModeSessionController` pattern
5. **Foreground timer only for MVP:** No persistence across app termination initially

**New Dependencies:**
- `lottie: ^3.1.0` for sleep animation

See `design.md` for detailed architectural decisions and component diagrams.

## Risks and Mitigations

| Risk | Mitigation |
|------|------------|
| External app audio control may not work on all apps | Implement best-effort approach using platform APIs; document limitations |
| Platform differences (Android vs iOS) for media control | Abstract platform-specific code behind service interface |
| Timer may not survive app termination | Phase 1: foreground only; Phase 2: add persistence if needed |

## Success Criteria

- [ ] Users can access sleep timer from bottom navigation
- [ ] Users can set timer duration (5min, 10min, 15min, 30min, 1hr, custom)
- [ ] Users can choose to play WillUp white noise during timer
- [ ] Timer displays countdown accurately
- [ ] Timer automatically stops WillUp audio when complete
- [ ] Timer attempts to stop external media playback when complete
- [ ] Notification shown when timer completes
- [ ] UI follows dark theme and Material Design guidelines

## Related Changes

None (initial implementation)

## Rollout Plan

1. Implement sleep timer core functionality
2. Test with WillUp white noise
3. Test with external apps (Spotify, YouTube, etc.)
4. Release as experimental feature
5. Gather feedback and iterate
