# Design: Multi-Mission Progression System

## Context
The alarm system currently supports configuring up to 3 missions per alarm via the `List<MissionRequirement> missions` field in the Alarm model. However, the execution flow only handles the first mission. After completing it, the alarm is dismissed immediately, ignoring any subsequent missions. This violates user expectations and the stated feature requirement that users must complete ALL configured missions.

### Current Flow
```
Alarm Rings → Start Mission → Execute First Mission → Success → Alarm Dismissed
                                     ↓
                               (missions[1], missions[2] ignored)
```

### Target Flow
```
Alarm Rings → Start Mission → Execute Mission 1 → Success → Execute Mission 2 → Success → Execute Mission 3 → Success → Alarm Dismissed
                                     ↓ timeout                     ↓ timeout                     ↓ timeout
                                 Alarm Resumes                 Alarm Resumes                 Alarm Resumes
```

## Goals / Non-Goals

### Goals
- Enable sequential execution of all configured missions (1-3 missions)
- Track mission progress and display it to the user
- Reset progress if user times out on any mission
- Support different mission types in sequence (selfie, voice, shake)
- Maintain 30-second timeout per mission (not cumulative)

### Non-Goals
- Parallel mission execution (missions must be sequential)
- Skipping missions (user must complete all in order)
- Resuming from last completed mission after timeout (timeout resets progress)
- Mission reordering during execution (order is fixed from alarm configuration)

## Decisions

### Decision 1: Mission Orchestrator Service
**What**: Create a dedicated `MissionOrchestrator` service to manage progression logic.

**Why**:
- Centralized logic for determining next mission
- Easy to unit test progression rules
- Can be reused if we add mission progression UI elsewhere
- Avoids duplicating navigation logic across mission execution screens

**Implementation**:
```dart
class MissionOrchestrator {
  // Returns next mission or null if complete
  MissionRequirement? getNextMission(
    List<MissionRequirement> missions,
    int currentIndex
  );

  // Check if current mission is the last one
  bool isLastMission(
    List<MissionRequirement> missions,
    int currentIndex
  );

  // Get appropriate execution route for mission type
  String getMissionExecutionRoute(MissionRequirement mission);
}
```

**Alternatives Considered**:
- Inline logic in each execution screen → Rejected: Duplicates logic, hard to test
- Provider-based state management → Rejected: Overkill for simple sequential flow

### Decision 2: Pass Mission Context via Navigation
**What**: Pass `missions`, `missionIndex`, `totalMissions`, and `alarmId` through navigation extra data.

**Why**:
- Each execution screen needs full context to determine next step
- Avoids needing global state for mission progression
- Router already supports extra data for complex navigation
- Easy to serialize for deep linking (future consideration)

**Implementation**:
```dart
context.go(
  '/missions/execute',
  extra: {
    'alarmId': alarmId,
    'missions': missions,  // Full list
    'missionIndex': 0,     // Current mission
    'totalMissions': 3,    // For progress indicator
  },
);
```

**Alternatives Considered**:
- Global provider for current mission state → Rejected: Creates lifecycle issues
- Query parameters → Rejected: Cannot pass complex objects (MissionRequirement list)

### Decision 3: Progress Resets on Timeout
**What**: If user times out on any mission (30s inactivity), all progress resets and next attempt starts from mission 1.

**Why**:
- Simpler to implement (no partial state persistence)
- Aligns with "wake up fully" philosophy (shouldn't reward half-effort)
- Avoids complex timeout state recovery logic
- Matches existing single-mission behavior

**Alternatives Considered**:
- Resume from last completed mission → Rejected: Requires persistent state, complex recovery logic
- Allow skipping failed missions → Rejected: Defeats purpose of mission-based alarms

### Decision 4: Success Screen Shows Final vs Intermediate Completion
**What**: Success screen receives `isFinalMission` flag to differentiate between intermediate and final mission completion.

**Why**:
- Intermediate success: Quick transition to next mission (1s delay)
- Final success: Full success celebration + alarm dismissal (2s delay)
- User needs feedback after each mission completion

**Implementation**:
- Intermediate: "Mission Complete!" + quick transition (1s)
- Final: "All Missions Complete!" + celebration + alarm dismissal (2s)

**Alternatives Considered**:
- Skip intermediate success screens → Rejected: User needs feedback after each completion
- Same success screen for all → Rejected: Doesn't celebrate full completion appropriately

### Decision 5: Mission Progress Indicator Placement
**What**: Display "Mission X of Y" in the app bar of mission execution screens.

**Why**:
- Always visible without cluttering main UI
- Standard placement for contextual information
- Doesn't interfere with mission-specific UI (camera preview, shake counter, etc.)

**Alternatives Considered**:
- Floating overlay → Rejected: Can obscure mission UI
- Bottom of screen → Rejected: Common position for action buttons
- Hide for single mission → Accepted: Progress indicator can be hidden when totalMissions == 1

## Risks / Trade-offs

### Risk 1: Navigation Complexity
**Risk**: Passing mission context through multiple navigation levels could lead to bugs.

**Mitigation**:
- Use strongly-typed extra data structure
- Validate mission context at each screen's initState
- Add debug logging for navigation flow
- Test all progression paths (single, double, triple missions)

### Risk 2: Timeout State Synchronization
**Risk**: 30-second timeout must reset properly between missions.

**Mitigation**:
- Cancel previous timeout on mission success
- Start fresh timeout when next mission begins
- Use native AlarmManager timeout (already implemented for single mission)
- Test timeout behavior at each mission boundary

### Risk 3: Voice and Shake Mission Integration
**Risk**: Voice and shake missions are not yet implemented, but progression system must support them.

**Mitigation**:
- Design orchestrator to handle mission type routing generically
- Use `MissionRequirement.when()` pattern matching for type detection
- Return appropriate execution routes based on mission type
- Test progression with selfie missions only for MVP, design extensible for future mission types

### Trade-off: Progress Reset on Timeout
**Trade-off**: Users who complete 2 of 3 missions but timeout on the third must restart from mission 1.

**Rationale**:
- Simpler implementation (no partial state persistence)
- Encourages full wakefulness (aligns with app philosophy)
- Avoids complex state recovery edge cases

**User Impact**: May frustrate users initially, but reinforces discipline-building core value.

## Migration Plan

### Phase 1: Add Orchestrator and Update Routes (Non-Breaking)
1. Create `MissionOrchestrator` service
2. Update router to accept new optional parameters
3. Update alarm ringing screen to pass full mission context
4. **No breaking changes** - existing single-mission flow continues to work

### Phase 2: Update Mission Execution Screens (Feature Complete)
1. Update `SelfieExecutionScreen` to accept mission index
2. Add progress indicator UI
3. Implement next mission navigation logic
4. Update success screen with final/intermediate distinction

### Phase 3: Testing and Validation
1. Test single mission (regression test)
2. Test two missions
3. Test three missions
4. Test timeout at each mission position
5. Verify alarm dismissal only on final mission

### Rollback Strategy
- Orchestrator service is isolated, can be removed without affecting existing code
- Router changes are backwards compatible (optional parameters)
- If issues found, temporarily limit alarm creation UI to 1 mission until fixed

## Open Questions
1. **Voice and Shake mission execution screens**: How will they integrate with progression?
   - **Answer**: Design orchestrator to route based on mission type, implement selfie first, extend later

2. **Progress indicator for single mission alarms**: Show "Mission 1 of 1" or hide completely?
   - **Answer**: Hide when totalMissions == 1 (cleaner UX, no benefit to showing)

3. **Transition animation between missions**: Should we add a brief animation/transition screen?
   - **Answer**: Optional in Phase 3 (7.1), use success screen as natural transition for MVP
