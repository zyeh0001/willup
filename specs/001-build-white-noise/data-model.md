# Data Model — White Noise Session Playback

## Entity: Mode (existing, augmented)
| Field | Type | Notes |
|-------|------|-------|
| `id` | String | Identifier used by `ActiveModeSession`. |
| `whiteNoise` | bool | Whether white noise should auto-start for the mode. |
| `whiteNoiseSound` | `AlarmSound?` | Default bundled asset to load at session start. |
| `whiteNoiseVolume` | double | 0.0–1.0 gain applied to player; reused for overrides. |

**Relationships**: `Mode` → `ActiveModeSession` (1:1 when running). Mode values seed the playback controller each time a session starts.

## Entity: ActiveModeSession (existing)
No schema changes; controller will read `modeId`, `duration`, `strictMode`, and `endsAt` to decide when to stop playback automatically.

## Entity: WhiteNoisePlaybackState (new)
| Field | Type | Description |
|-------|------|-------------|
| `modeId` | String | Links playback to the running session. |
| `status` | enum { `disabled`, `preparing`, `playing`, `paused`, `stopped` } | High-level UI state. |
| `soundId` | String? | Asset identifier currently loaded (mode default or session override). |
| `sessionOverride` | bool | True if the current `soundId` differs from the mode default. |
| `volume` | double | Mirrors `whiteNoiseVolume`; future-proof for sliders. |
| `wasManuallyPaused` | bool | Tracks whether user paused explicitly (prevents auto-resume). |

**State transitions**:
```
disabled → preparing → playing
playing → paused (user tap or lifecycle event)
paused → playing (user tap)
playing|paused → stopped (session ends or controller stop)
stopped → disabled (tear down before next session)
```

## Entity: WhiteNoiseSelectionEvent (transient)
| Field | Type | Description |
|-------|------|-------------|
| `selectedSound` | `AlarmSound` | Asset returned by `SoundPickerModal`. |
| `shouldPersist` | bool | Always `false` for in-session picker per clarification; true only when editing Mode settings. |

## Derived Data
- **UI ViewModel (`WhiteNoiseControlViewData`)**  
  Combines `WhiteNoisePlaybackState` and Mode metadata to render label text (`Enabled`, `Paused`, `Disabled`), CTA label (Play/Pause), and whether the picker tap should be enabled.
- **Lifecycle Snapshot**  
  Minimal struct containing `status` + `soundId` persisted in-memory so that background/foreground transitions can rehydrate UI without writing to disk.
