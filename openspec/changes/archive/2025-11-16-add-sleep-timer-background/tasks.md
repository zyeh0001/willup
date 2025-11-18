## 1. Implementation
- [x] 1.1 Persist active sleep timer runs (start time, duration, white noise settings) immediately when starting.
- [x] 1.2 Schedule a silent/background completion trigger at end time that survives app kill; cancel it on stop, and stop audio without showing a notification.
- [x] 1.3 Restore any active timer on app launch: recompute remaining, restart countdown, or finalize if expired.
- [x] 1.4 Wire lifecycle: clear persisted state on completion/stop; guard against duplicate timers.
- [x] 1.5 Add tests covering persistence/restore and completion scheduling logic.
- [x] 1.6 Keep white noise playing after app kill by moving playback to an Android foreground service (with notification), and integrate start/stop with the sleep timer lifecycle.

## 2. Validation
- [x] 2.1 `openspec validate add-sleep-timer-background --strict`
- [x] 2.2 `flutter analyze`
- [x] 2.3 Relevant unit/widget tests
