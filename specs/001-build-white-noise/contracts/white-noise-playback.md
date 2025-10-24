# Contract — White Noise Playback Controller

This contract describes the API exposed by `WhiteNoisePlaybackController` (Riverpod `AsyncNotifier`) and the events consumed by UI + other controllers. All methods are synchronous wrappers over async work; return types are `Future<void>` unless noted.

| Command | Description | Inputs | Side Effects / Output |
|---------|-------------|--------|-----------------------|
| `prepareFromMode(Mode mode)` | Called when a session becomes active. Seeds player with mode defaults, configures `AudioSession`, and auto-plays if `mode.whiteNoise` is true. | `Mode` | Emits `WhiteNoisePlaybackState` with `status=playing` when enabled; `disabled` otherwise. |
| `togglePlayback()` | Handles Play/Pause button. If currently playing it pauses and marks `wasManuallyPaused=true`; if paused it resumes playback (unless `mode.whiteNoise` is false). | none | Updates `status` to `playing`/`paused`; UI rebuilds via provider. |
| `selectSound(AlarmSound sound, {bool sessionOnly})` | Replaces the active track. `sessionOnly` defaults to `true` for in-session picker; controller reloads audio seamlessly. | `soundId`, `sessionOnly` | Immediate crossover to new asset; retains `status` before selection (if playing → keep playing). |
| `handleLifecycleChange(AppLifecycleState state)` | Mirrors app background/foreground events. Keeps audio running but replays latest state to UI if coming back from background. When `wasManuallyPaused` is true, it never auto-resumes. | `state` | No audible change; ensures UI re-sync via state emission. |
| `stopAndReset()` | Called when session stops or user disables white noise mid-session. Tears down player, clears overrides, and emits `status=stopped` → `disabled`. | none | Releases audio resources, resets state to defaults. |

## Events & Streams
- `state` (Riverpod) — Always reflects latest `WhiteNoisePlaybackState`.
- `playbackEvents` (`just_audio`) — Internal stream used to detect unexpected errors; surfaced as `errorMessage` on the state when needed.

## Error Handling
1. Asset missing → emit `status=disabled` + `errorMessage`, do not crash session.
2. Audio session denied → bubble warning to Mode Session screen and disable controls.

## Consumers
- `ModeSessionScreen` subscribes to provider for UI.
- `ModeSessionController` invokes `prepareFromMode()`, `stopAndReset()`, and `handleLifecycleChange()`.
- Bottom-sheet picker calls `selectSound()` with `sessionOnly=true`.
