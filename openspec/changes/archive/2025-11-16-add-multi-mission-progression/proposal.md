# Add Multi-Mission Progression System

## Why
Currently, alarms support configuring up to 3 missions, but the execution flow only executes the first mission. After completing the first mission, the alarm is immediately dismissed and the success screen appears, ignoring any subsequent missions. This breaks the core feature promise that users must complete ALL configured missions before the alarm dismisses.

## What Changes
- Add mission progression tracking (current mission index)
- Modify mission success flow to check for remaining missions
- Navigate to next mission execution screen if missions remain
- Show mission progress indicator (e.g., "Mission 2 of 3")
- Only show success screen and dismiss alarm after ALL missions complete
- Handle mission timeout for each mission independently (30-second timer resets per mission)
- Support different mission types in sequence (selfie → voice → shake)

## Impact
- **Affected specs**: `mission-execution` (new capability spec with ADDED requirements for progression)
- **Affected code**:
  - Modified files:
    - `lib/features/alarm/presentation/alarm_ringing_screen.dart` - Pass all missions and current index (0)
    - `lib/features/missions/presentation/selfie_execution_screen.dart` - Accept mission index, check for next mission on success
    - `lib/features/missions/presentation/mission_success_screen.dart` - Remove direct alarm dismissal logic (will be handled by final mission completion)
    - `lib/app/router.dart` - Update mission execution routes to support mission index parameter
  - New files:
    - `lib/features/missions/services/mission_orchestrator.dart` - Manages mission progression logic
- **Dependencies**: None (uses existing mission models and navigation)
