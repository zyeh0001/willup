# Phase 0 Research - App Blocker for Modes

## Decision: Combine AccessibilityService with UsageEvents polling for launch interception
- **Rationale**: AccessibilityService callbacks deliver window state changes fast enough (<150 ms) to intercept both full screen and multi-window launches, while UsageEvents provides package level confirmation to avoid false positives from system dialogs. Using both lets the Flutter layer decide whether to relaunch the Mode Session or ignore benign events.
- **Alternatives considered**:
  - *UsageStatsManager polling only*: rejected because polling intervals under 500 ms drain battery and still miss split-screen overlays.
  - *Foreground overlay service*: rejected because Android 14 restrictions require special privileges and would conflict with strict mode UX.

## Decision: Extract browser URLs via accessibility node inspection with fallback heuristics
- **Rationale**: Inspecting `AccessibilityNodeInfo` for text fields labeled "url", "address", or known browser resource IDs covers Chrome, Samsung Internet, Edge, and custom tabs. When no explicit URL node is exposed, read top level window titles and match known social domains. This aligns with the specification requirement to cover all browsers and in-app webviews.
- **Alternatives considered**:
  - *VPN or private DNS profile*: rejected because it exceeds MVP scope and conflicts with the "soft block" experience.
  - *Notification listener only*: rejected because many browsers do not emit navigation notifications at blockable granularity.

## Decision: Permission onboarding sequence Usage Access -> Notification Listener -> Accessibility Service
- **Rationale**: Usage Access is prerequisite for confirming active packages; leading with it avoids repeated hops. Notification Listener next ensures the service can read navigation notifications for edge browsers. Accessibility Service last lets us open Android settings directly and highlight the toggle with on-screen guidance. The sequence matches increasing sensitivity, giving users context about why deeper access is needed.
- **Alternatives considered**:
  - *Accessibility first*: rejected because some devices block enabling Accessibility Service unless Usage Access is granted.
  - *Single combined screen*: rejected because system intents cannot be stacked and would confuse users.

## Decision: Prevent overlapping Modes by enforcing single active Mode guard
- **Rationale**: The constitution requires strict mode persistence and the spec mandates avoiding conflicting block lists. A guard that refuses to start a second Mode until the first stops keeps the block list deterministic and simplifies logging.
- **Alternatives considered**:
  - *Union blocked lists*: rejected in clarification because product wants conflicts resolved upfront.
  - *Priority rules by mode type*: rejected as unnecessary complexity for MVP.

## Decision: Performance guardrails for background monitoring
- **Rationale**: Accessibility event handling should debounce repeated events from the same package and run on a background isolate to keep UI at 60 fps. Batch writing block logs to Hive when Mode ends prevents frequent disk writes during long sessions.
- **Alternatives considered**:
  - *Per-event persistence*: rejected due to IO overhead.
  - *Main isolate event processing*: rejected because it risks jank when multiple windows open quickly.
