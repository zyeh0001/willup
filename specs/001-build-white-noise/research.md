# Phase 0 Research — White Noise Session Playback

## Background Audio Engine
- **Decision**: Use a dedicated `just_audio` `AudioPlayer` instance managed by a new `WhiteNoisePlaybackController`.
- **Rationale**: `just_audio` already ships with the app, supports seamless looping, exposes `AudioSession` integration for background playback, and is lightweight enough to live inside the feature module. Re-using `audioplayers` (currently only used for previews) would require extra work to keep a long-running instance alive through lifecycle events and provides less precise state callbacks.
- **Alternatives considered**:
  - `audioplayers` background instance — rejected because it lacks reliable background looping on iOS without additional services and would duplicate logic already handled better by `just_audio`.
  - `audio_service` with isolates — overkill for a single looping sound; adds notification channel requirements we do not need for MVP.

## Lifecycle Handling Strategy
- **Decision**: Attach an `AppLifecycleListener` inside the playback controller to mirror app foreground/background transitions and re-emit the persisted state without stopping audio.
- **Rationale**: Modes promise uninterrupted focus audio; pausing/resuming on lifecycle events would create audible gaps. Tracking lifecycle events lets us refresh UI state when the user returns, while allowing the audio engine to keep running via `AudioSession` and `playbackEventStream`.
- **Alternatives considered**:
  - Force-stop playback on `AppLifecycleState.paused` and restart on resume — rejected because it introduces delays, disrupts immersion, and risks forgetting manual pause state.
  - Rely solely on `just_audio` listeners without lifecycle awareness — rejected because UI state could desync after the app resumes; we need to trigger Riverpod updates.

## Session-Level Sound Selection
- **Decision**: Store per-session overrides (user picks a new white-noise sound mid-session) in controller memory and reset them whenever `ModeSessionController.stop()` fires.
- **Rationale**: Clarification states that picker changes during a session should not persist across future runs. Keeping overrides in-memory ensures we fall back to the Mode’s saved default next time without additional writes to the modes repository.
- **Alternatives considered**:
  - Write overrides back to the Mode immediately — contradicts requirements and risks unintended persistence.
  - Stash overrides in `SharedPreferences` alongside `ActiveModeSession` — unnecessary I/O for a value that only lives for the active session and complicates reset logic.

## UI Control Contract
- **Decision**: Replace the current check/cancel icon row with a `WhiteNoiseControlCard` widget that exposes Play/Pause buttons, state labels, and taps-through to the existing `SoundPickerModal`.
- **Rationale**: Encapsulating UI logic in its own widget keeps `ModeSessionScreen` lean, surfaces consistent affordances (button area vs. card tap), and simplifies widget testing of state transitions.
- **Alternatives considered**:
  - Patch existing `OptionCard` with new affordances — would entangle generic shared widget with feature-specific behavior and make it harder to keep styles aligned with future requirements.
  - Navigate to a standalone white-noise screen — violates non-goal of avoiding layout changes and adds friction vs. inline controls.
