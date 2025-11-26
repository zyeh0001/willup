# Proposal: add-shape-mission

## Summary

Add a new "Perfect Shape Mission" that requires users to draw a shape (circle, triangle, or square) in one continuous stroke on a blank canvas to dismiss their alarm. This mission replaces the previously planned "Repeat Sentence Mission" and provides a purely visual, offline mission type that requires motor coordination and focus to complete.

## Why

The "Repeat Sentence Mission" (voice-based) has been removed from MVP scope and replaced with a "Perfect Shape Mission" (drawing-based). This change:

- **Eliminates audio dependencies**: No microphone permission, no speech-to-text packages, no ambient noise issues
- **Provides offline-first experience**: All validation is geometric and runs locally in <100ms
- **Increases engagement**: Drawing requires fine motor coordination and focus, effectively waking users
- **Simplifies the codebase**: Removes voice-related complexity while adding a visually compelling mission type

## Motivation

- **Cognitive Engagement**: Drawing shapes requires focus and fine motor control, effectively waking users up
- **Fully Offline**: No cloud APIs, speech recognition, or external dependencies required
- **Fast Feedback**: Near-instant validation (<100ms) with geometric algorithms
- **Configurable Difficulty**: Users can choose shape types and passing score thresholds (60%-90%)
- **Privacy-Friendly**: No audio recording, no image storage, no data transmission

## Scope

### In Scope

- Shape mission model with configuration (eligible shapes, passing score)
- Drawing canvas UI with GestureDetector + CustomPainter
- Geometric shape validation using vector math and path analysis
- Shape normalization (position, scale, rotation)
- Point-distance matching algorithm for accuracy scoring
- Real-time visual feedback during drawing
- Haptic feedback on failure
- Integration with existing mission orchestration
- Preview mode ("Try Now" support)
- Mission configuration modal in missions page

### Out of Scope

- Complex shape recognition (only circle, triangle, square)
- Multi-stroke drawing (single continuous stroke only)
- Stroke replay or history
- Cloud-based validation

## Dependencies

### New Packages

- `vector_math` - Geometric calculations and normalization
- `path_parsing` - Path resampling and smoothing
- `vibration` - Haptic feedback on failure

### Existing Infrastructure

- Mission orchestration service (from mission-execution spec)
- Mission preview mode (from mission-preview spec)
- Idle timer service (existing)
- Dark theme styling (app/theme)

## Related Specs

- `missions` - Core mission execution patterns
- `mission-execution` - Sequential progression and orchestration
- `mission-preview` - Preview mode support

## Risks

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Drawing inaccuracy on small screens | Medium | Medium | Provide generous drawing area, tune thresholds |
| Difficulty detecting valid shapes | Low | High | Use well-tested geometric algorithms, extensive threshold testing |
| Performance on older devices | Low | Medium | Keep algorithms simple, avoid heavy computations |

## Open Questions

None - requirements are well-defined.
