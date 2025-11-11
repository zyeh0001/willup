# Add Mission Try Now Feature

## Why
Users cannot preview or test missions before adding them to alarms. The "Try Out" button in the mission detail modal is stubbed with a TODO comment and only shows a SnackBar. Users need a way to experience missions hands-on before committing them to their alarms, which helps them:
1. Understand how each mission type works
2. Test difficulty settings (shake count, selfie options)
3. Build confidence in choosing the right missions for their wake-up routine

## What Changes
- Implement navigation from "Try Out" button to mission execution screen
- Add "preview mode" support to mission execution screens (no alarm dismissal)
- After mission completion in preview mode, navigate back to missions page with success feedback
- Support all mission types: Selfie, Shake Phone (Voice and Photo when implemented)
- Pass current configuration settings to preview execution (e.g., shake count, mirror requirement)

## Impact
- **Affected specs**: `mission-preview` (new capability)
- **Affected code**:
  - Modified files:
    - `lib/features/missions/presentation/missions_page.dart` - Replace SnackBar stub with navigation to execution screen in preview mode
    - `lib/features/missions/presentation/selfie_execution_screen.dart` - Add optional preview mode parameter, skip alarm dismissal in preview mode
    - `lib/features/missions/presentation/mission_success_screen.dart` - Accept preview mode parameter, navigate back to missions page instead of dismissing alarm
    - `lib/app/router.dart` - Add `/missions/preview` route for preview mode execution
  - No new files needed
- **Dependencies**: Reuses existing mission execution infrastructure
