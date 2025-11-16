## Why
- Users expect the sleep timer to finish even if the app is closed or killed; the current in-memory countdown stops when the process ends.

## What Changes
- Persist sleep timer runs (start time, duration, white-noise choice) so they can be restored after app restarts.
- Schedule a background completion action (no user notification) at the target end time so playback/white noise stops even if the app is killed.
- Restore any active timer on launch and reconcile progress/completion.
- Cancel scheduled completion actions and persisted state when the timer is stopped early.

## Impact
- Affected capability: sleep timer (new background/persistence behavior).
- Affected code: sleep timer controller/provider, persistence layer, background completion scheduling, app launch handling.
