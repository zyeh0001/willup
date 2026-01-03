import 'package:willup/features/alarm/models/mission_requirement.dart';

/// Mission Orchestrator Service
/// Manages sequential mission progression logic and determines next mission navigation
///
/// MULTI-MISSION IMPLEMENTATION PATTERN:
/// When implementing new mission execution screens follow this pattern:
///
/// 1. Accept these constructor parameters:
///    - alarmId: String
///    - missions: `List<dynamic>?` (for multi-mission support)
///    - missionIndex: int? (current mission index, 0-based)
///    - totalMissions: int? (for progress display)
///    - [mission-specific params like requireMirror, targetCount, etc.]
///
/// 2. Show mission progress indicator (if totalMissions > 1):
///    - Display "Mission X of Y" at top of screen
///
/// 3. On mission success:
///    a. Cancel native timeout
///    b. Check if more missions exist using MissionOrchestrator.isLastMission()
///    c. If NOT last mission:
///       - Show intermediate success overlay (green checkmark, 1.5 seconds)
///       - Get next mission using MissionOrchestrator.getNextMission()
///       - Navigate using `context.pushReplacement(route, extra: {...})`
///         where `route = MissionOrchestrator().getMissionExecutionRoute(nextMission)`
///       - Pass updated missionIndex (currentIndex + 1)
///    d. If last mission:
///       - Navigate to final success screen: context.go('/missions/success?alarmId=...')
///
/// 4. On mission failure (8 attempts):
///    - Show "Skip" button
///    - On skip: navigate to next mission (or success if last)
///
/// 5. On idle timeout:
///    - Navigate back to alarm ringing screen
///    - User restarts from first mission (index 0)
///
/// See SelfieExecutionScreen for reference implementation.
class MissionOrchestrator {
  /// Returns the next mission in the sequence, or null if all missions are complete
  MissionRequirement? getNextMission(
    List<MissionRequirement> missions,
    int currentIndex,
  ) {
    final nextIndex = currentIndex + 1;
    if (nextIndex < missions.length) {
      return missions[nextIndex];
    }
    return null; // All missions complete
  }

  /// Check if the current mission is the last one in the sequence
  bool isLastMission(List<MissionRequirement> missions, int currentIndex) {
    return currentIndex == missions.length - 1;
  }

  /// Get the appropriate execution route for a given mission type
  /// Returns different routes based on mission configuration to ensure unique paths
  String getMissionExecutionRoute(MissionRequirement mission) {
    return mission.when(
      selfie: (requireMirror, _, _) =>
          requireMirror
              ? '/missions/execute/selfie-mirror'
              : '/missions/execute/selfie',
      shape: (_, _, _) => '/missions/execute/shape',
      shake: (_, _, _) => '/missions/execute/shake',
    );
  }
}
