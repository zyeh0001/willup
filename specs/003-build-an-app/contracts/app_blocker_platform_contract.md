# Contract: Native App Blocker Platform Channel

**Channel**: `com.willup.app_blocker/service`

| Method | Caller | Params | Response | Notes |
|--------|--------|--------|----------|-------|
| `initializeService` | Flutter | `{ modeId: String, targets: List<BlockedTargetDto>, strict: bool }` | `{ status: "ok", granted: PermissionSnapshotDto }` | Registers the active Mode session and primes native caches. Returns the current permission state.
| `updateTargets` | Flutter | `{ targets: List<BlockedTargetDto> }` | `{ status: "ok" }` | Called when user edits the block list mid-session. Native layer must swap lists atomically.
| `stopService` | Flutter | `{ modeId: String }` | `{ status: "ok" }` | Shuts down monitoring when Mode ends.
| `onBlockEvent` | Native (event channel) | `{ modeId, targetId, targetType, surface, timestamp }` | Stream | Emitted whenever native layer intercepts an app or website. Flutter listener logs the attempt and navigates to Mode Session.
| `requestPermissions` | Flutter | `{ permissions: ["usage", "notification", "accessibility"] }` | `{ status: "ok", missing: [String] }` | Triggers native helper to open the appropriate settings screens in sequence.

## DTO Definitions

### BlockedTargetDto
- `id`: String (package name or domain)
- `type`: String (`app` or `website`)
- `label`: String

### PermissionSnapshotDto
- `usageAccess`: bool
- `notificationListener`: bool
- `accessibility`: bool

## Error Handling
- All method responses include optional `errorCode` and `message` fields when `status != "ok"`.
- Native layer must throttle `onBlockEvent` to one event per target per 2 seconds to prevent flooding.
