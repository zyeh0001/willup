# Data Model - App Blocker for Modes

## Mode (existing entity, extended)
- **id**: String (UUID) - immutable primary key.
- **name**: String - validated non-empty, max 40 chars.
- **type**: Enum {preSleep, focus, custom} - aligns with constitution principle VI.
- **schedule**: Schedule? - existing structure, mutually exclusive with timer.
- **timer**: Duration? - optional; enforced that either schedule or timer is set.
- **strictMode**: bool - determines UI state of Mode Session controls.
- **appBlocker**: AppBlockerSettings - new nested object described below.

## AppBlockerSettings (new)
- **enabled**: bool - drives toggle in edit screen and monitoring activation.
- **blockedTargets**: List<BlockedTarget> - empty list allowed only when `enabled == false`.
- **lastSavedAt**: DateTime - used for telemetry and conflict detection.
- **permissionState**: PermissionSnapshot - captures last known permission status when Mode saved.

## BlockedTarget (new polymorphic entity)
- **id**: String - canonical identifier (`packageName` for apps, normalized domain for websites).
- **type**: Enum {app, website} - determines handling path.
- **label**: String - localized display name in UI.
- **icon**: String? - asset or URI to cached icon (optional for websites).
- **createdAt**: DateTime - when added to Mode; used for sorting.
- **addedByUser**: bool - `false` for default websites so UI can reset groups.

## PermissionSnapshot (new value object)
- **usageAccessGranted**: bool.
- **notificationListenerGranted**: bool.
- **accessibilityGranted**: bool.
- **lastPromptTimestamp**: DateTime? - determines when to re-show onboarding guidance.
- **notes**: String? - optional reason or remediation message shown to user.

## BlockAttemptLog (new)
- **id**: String (UUID).
- **modeId**: String - foreign key to Mode.
- **targetId**: String - references BlockedTarget.id.
- **targetType**: Enum {app, website}.
- **timestamp**: DateTime - when block triggered.
- **surface**: Enum {fullScreen, splitScreen, popUp, webView} - used for analytics and debugging.
- **result**: Enum {redirected, bypassed, error} - ensures reliability metrics.

### Relationships and Constraints
- `Mode.appBlocker.blockedTargets` cardinality: 0..N, but UI enforces at least one selection before saving when `enabled == true`.
- `BlockedTarget` entries are scoped per Mode; no global pool required, but defaults seeded via configuration provider.
- `BlockAttemptLog` records persist per Mode session and are purged when logs exceed 200 entries per Mode to avoid growth.
- When `AppBlockerSettings.enabled == false`, monitoring services must ignore `blockedTargets` but retain the list for future toggles.
