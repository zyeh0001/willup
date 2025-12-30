# Proposal: Enhance Modes UI and Audio

**Change ID:** `enhance-modes-ui-audio`
**Type:** enhancement
**Status:** draft
**Scope:** modes-ui, modes-audio

## Why

### Current Pain Points
1. **Mode Creation Friction**: Users must select a type (Sleep/Focus/Custom) in a bottom sheet before accessing mode settings, adding unnecessary steps
2. **Limited Audio Options**: Modes only support white noise, while the Sleep Timer feature already has external music integration (Spotify, system audio, etc.)
3. **UI Inconsistency**: The three-dot overflow menu in Modes differs visually from the Alarms page
4. **Incomplete Session End Behavior**: External music doesn't stop when mode sessions end

### Goals
- **Simplify mode creation**: Direct navigation to settings page, default all new modes to Custom type
- **Extend audio capabilities**: Add external music option to all modes (Sleep, Focus, Custom)
- **Unify UI patterns**: Ensure overflow menus and modals match the Alarms page design
- **Complete audio lifecycle**: Automatically stop external music when mode sessions end

## What Changes

Simplify the Modes feature by removing the type selection flow during creation, adding external music support (reusing Sleep Timer infrastructure), and ensuring UI consistency with the Alarms feature. This change makes mode creation more streamlined, extends audio capabilities to all mode types, and unifies the UI patterns across the app.

## Capabilities

This change introduces or modifies the following capabilities:

1. **modes-creation-flow** (new)
   - Streamlined mode creation without type selection
   - All newly created modes default to Custom type

2. **modes-audio-external** (new)
   - External music source option in mode settings
   - Reuses Sleep Timer's media controller integration
   - Auto-stop external music when mode session ends

3. **modes-ui-consistency** (new)
   - Three-dot menu matches Alarms page design
   - Discard Changes modal matches Start Mode modal design

4. **modes-settings-page** (new)
   - Settings page without type selection UI
   - External music option in audio settings
   - Sleep-specific explanatory note for audio behavior

## Design Documents

- None required (straightforward UI/integration changes)

## Related Changes

- Depends on: `add-sleep-timer` (for media controller service)
- Blocks: None
- Related to: Recent Modes UI refresh (2025-12-19) that simplified modes list page

## Implementation Approach

### A) Mode Creation Flow
- Remove type selection bottom sheet
- Navigate directly to Mode Settings page on "+" tap
- Set `ModeType.custom` as default for all new modes

### B) Mode Settings Page
- Remove type segmented control and helper text
- Keep Sleep/Focus name locking behavior (no UI changes)
- Add "External Music Source" option to audio section (all modes)
- Add Sleep-only explanatory note: "Sleep mode behavior: Audio will automatically stop when the session ends."

### C) Audio Integration
- Reuse `MediaControllerService` from Sleep Timer feature
- Add external music option to Mode audio settings
- Implement stop logic on mode session end:
  - Natural end (duration reached)
  - Forced termination (non-strict mode stop)
- Store external music selection in Mode model

### D) UI Consistency
- Extract alarm card three-dot menu into shared component
- Apply to Modes page for identical visual style, spacing, animation
- Update Discard Changes modal to match Start Mode modal design:
  - Same layout, typography, spacing, button alignment
  - Keep red styling for destructive "Discard" action

## Testing Strategy

### Unit Tests
- Mode creation defaults to Custom type
- External music option available for all mode types
- Media stop logic triggers on session end paths

### Widget Tests
- Mode Settings page audio section shows external music option
- Sleep mode shows explanatory note, Focus mode does not
- Three-dot menu component renders identically on Alarms and Modes pages
- Discard Changes modal matches Start Mode modal design

### Integration Tests
- External music stops when mode session ends naturally
- External music stops when user stops non-strict mode session early
- Mode creation flow navigates directly to settings without type selection

## Migration Impact

### Data Model Changes
- Add `externalMusicSource` field to Mode model (nullable)
- Existing modes without this field continue to work (null = not using external music)

### User Experience Changes
- Users no longer see type selection bottom sheet when creating modes
- All new modes are Custom type by default
- Users can now select external music for any mode type

### Backward Compatibility
- Fully backward compatible
- No breaking changes to existing mode data
- New field is optional/nullable

## Risks & Mitigation

| Risk | Severity | Mitigation |
|------|----------|------------|
| External music integration may not work on all platforms | Medium | Leverage existing Sleep Timer implementation which already handles platform differences |
| Users may expect type selection during creation | Low | Type selection was primarily a template system; Custom mode allows full configuration |
| Shared menu component may drift between features | Low | Document component as shared in codebase, add widget tests for consistency |

## Open Questions

1. Should Focus mode also show the auto-stop audio note, or keep it Sleep-only as specified?
   - **Spec says**: Sleep-only
   - **Decision**: Keep Sleep-only per requirements

2. Should external music be the default audio option for new modes?
   - **Current**: No default specified
   - **Decision**: Default to "None/Off" for consistency with existing behavior

## Validation Criteria

- [ ] No type selection bottom sheet appears when creating a mode
- [ ] New modes have `type: ModeType.custom` by default
- [ ] External music option appears in audio settings for Sleep, Focus, and Custom modes
- [ ] Sleep mode shows explanatory note below audio settings
- [ ] External music stops when mode session ends (all end paths)
- [ ] Three-dot menu on Modes cards visually matches Alarms page menu
- [ ] Discard Changes modal matches Start Mode modal design (layout, typography, spacing)
