import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';

/// Lifecycle observer that triggers a callback when the app resumes.
///
/// Used by mission execution screens to check if a timeout occurred
/// while the app was backgrounded.
class MissionLifecycleObserver extends WidgetsBindingObserver {
  MissionLifecycleObserver({required this.onResume});

  final Future<void> Function() onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResume();
    }
  }
}

/// Common state and behavior for mission execution screens.
///
/// This mixin provides:
/// - Timeout progress tracking with visual progress bar
/// - Mission completion and navigation handling
/// - Lifecycle management for detecting timeouts on app resume
///
/// Usage:
/// ```dart
/// class _MyMissionScreenState extends ConsumerState<MyMissionScreen>
///     with MissionExecutionMixin {
///   @override
///   String get alarmId => widget.alarmId;
///
///   @override
///   bool get previewMode => widget.previewMode;
///
///   // ... etc
/// }
/// ```
mixin MissionExecutionMixin<T extends StatefulWidget> on State<T> {
  // Abstract getters that must be implemented by the mixing class
  String get alarmId;
  bool get previewMode;
  List<MissionRequirement>? get missions;
  int? get missionIndex;
  int? get totalMissions;
  bool get isEarlyWake;

  // Timeout progress tracking state
  double timeoutProgress = 0.0;
  DateTime? timeoutStartTime;
  Timer? progressTimer;
  static const timeoutDuration = 30; // seconds

  // Lifecycle and navigation state
  bool isDisposing = false;
  bool navigatingToNextMission = false;
  bool showingIntermediateSuccess = false;

  // Lifecycle observer
  MissionLifecycleObserver? lifecycleObserver;

  final MissionOrchestrator orchestrator = MissionOrchestrator();

  /// Initialize mission execution (call in initState after super.initState)
  ///
  /// Set [setupTimeout] to false if you want to handle timeout setup manually.
  void initMissionExecution({bool setupTimeout = true}) {
    lifecycleObserver = MissionLifecycleObserver(
      onResume: checkTimeoutOnResume,
    );
    WidgetsBinding.instance.addObserver(lifecycleObserver!);

    if (!previewMode && setupTimeout) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await saveAlarmConfigForTimeout();
        await NativeAlarmService.scheduleMissionTimeout(
          alarmId: alarmId,
          timeoutSeconds: 30,
        );
        debugPrint('⏰ Native mission timeout scheduled - 30 seconds');
        startProgressTimer();
      });
    }
  }

  /// Dispose mission execution resources (call in dispose before super.dispose)
  void disposeMissionExecution() {
    isDisposing = true;
    progressTimer?.cancel();

    if (lifecycleObserver != null) {
      WidgetsBinding.instance.removeObserver(lifecycleObserver!);
    }

    if (!previewMode && !navigatingToNextMission) {
      NativeAlarmService.cancelMissionTimeout(alarmId);
    }

    if (!previewMode) {
      unawaited(NativeAlarmService.clearMissionActive(alarmId: alarmId));
    }
  }

  /// Pause the alarm during mission execution
  Future<void> pauseAlarm() async {
    if (previewMode) return;

    try {
      final nativeId = AlarmIdUtils.toNativeId(alarmId);
      await NativeAlarmService.stopAlarmService(alarmId: nativeId);
      debugPrint('🔇 Alarm paused for mission execution');
      await NativeAlarmService.setMissionActive(alarmId, nativeId: nativeId);
      debugPrint('📟 Mission marked active for $alarmId');
    } catch (e) {
      debugPrint('Failed to pause alarm: $e');
    }
  }

  /// Reset the idle timer when user performs an action
  Future<void> resetIdleTimer() async {
    if (previewMode) return;

    debugPrint('🔄 Resetting idle timer due to user activity');

    try {
      await NativeAlarmService.cancelMissionTimeout(alarmId);
      await NativeAlarmService.scheduleMissionTimeout(
        alarmId: alarmId,
        timeoutSeconds: 30,
      );
      startProgressTimer();
      debugPrint('✅ Idle timer reset - 30 seconds');
    } catch (e) {
      debugPrint('Failed to reset idle timer: $e');
    }
  }

  /// Save alarm configuration for timeout resume
  Future<void> saveAlarmConfigForTimeout() async {
    if (previewMode) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('timeout_alarm_id', alarmId);
      debugPrint('💾 Saved alarm config for timeout resume');
    } catch (e) {
      debugPrint('Failed to save alarm config: $e');
    }
  }

  /// Check if timeout occurred while app was backgrounded
  Future<void> checkTimeoutOnResume() async {
    debugPrint('⏰ App resumed, checking if native timeout occurred');

    if (!mounted || isDisposing) {
      debugPrint('⏰ Widget not mounted, skipping timeout check');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final timeoutOccurred = prefs.getBool('timeout_occurred') ?? false;

    if (timeoutOccurred) {
      debugPrint(
        '⏰ Native timeout detected! Clearing flag and ensuring navigation',
      );
      await prefs.remove('timeout_occurred');
      await prefs.remove('timeout_alarm_id');
      await prefs.remove('timeout_timestamp');

      if (mounted && !isDisposing) {
        debugPrint('⏰ Navigating back to alarm ringing screen');
        context.go('/alarm-ringing');
      }
    }
  }

  /// Start the visual progress timer
  void startProgressTimer() {
    if (previewMode) return;

    timeoutStartTime = DateTime.now();
    timeoutProgress = 0.0;

    progressTimer?.cancel();
    progressTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || isDisposing) {
        timer.cancel();
        return;
      }

      // Guard against null timeoutStartTime (race condition protection)
      final startTime = timeoutStartTime;
      if (startTime == null) {
        timer.cancel();
        return;
      }

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      final progress = elapsed / (timeoutDuration * 1000);

      if (mounted) {
        setState(() {
          timeoutProgress = progress.clamp(0.0, 1.0);
        });
      }

      if (progress >= 1.0) {
        timer.cancel();
      }
    });
  }

  /// Cancel the mission timeout (call when mission succeeds)
  Future<void> cancelMissionTimeout() async {
    if (previewMode) return;

    try {
      await NativeAlarmService.cancelMissionTimeout(alarmId);
      debugPrint('✅ Mission timeout cancelled');
    } catch (e) {
      debugPrint('Failed to cancel timeout: $e');
    }
  }

  /// Validates that the mission index is within bounds of the missions list.
  ///
  /// Returns true if the index is valid, false otherwise.
  /// Logs an error and navigates to success screen if invalid.
  bool _validateMissionIndex(List<MissionRequirement> missionsList, int index) {
    if (index < 0 || index >= missionsList.length) {
      debugPrint(
        '⚠️ Invalid mission index: $index (list size: ${missionsList.length})',
      );
      return false;
    }
    return true;
  }

  /// Handle mission completion - navigate to next mission or success screen
  Future<void> handleMissionCompletion({
    required bool showIntermediateSuccess,
  }) async {
    if (!mounted || isDisposing) return;

    final missionsList = missions;
    final currentIndex = missionIndex;

    if (missionsList != null && currentIndex != null) {
      // Validate current mission index before proceeding
      if (!_validateMissionIndex(missionsList, currentIndex)) {
        debugPrint('⚠️ Current mission index out of bounds, going to success');
        await navigateToSuccessScreen();
        return;
      }

      final isLastMission = orchestrator.isLastMission(
        missionsList,
        currentIndex,
      );

      if (!isLastMission) {
        final nextIndex = currentIndex + 1;

        // Validate next mission index before navigation
        if (!_validateMissionIndex(missionsList, nextIndex)) {
          debugPrint('⚠️ Next mission index out of bounds, going to success');
          await navigateToSuccessScreen();
          return;
        }

        final nextMission = orchestrator.getNextMission(
          missionsList,
          currentIndex,
        );

        if (nextMission != null) {
          navigatingToNextMission = true;

          if (showIntermediateSuccess) {
            setState(() {
              showingIntermediateSuccess = true;
            });

            await Future.delayed(const Duration(milliseconds: 1500));
            if (!mounted || isDisposing) return;
          }

          navigateToNextMission(
            mission: nextMission,
            nextIndex: nextIndex,
            missionsList: missionsList,
          );
          return;
        }
      }
    }

    await navigateToSuccessScreen();
  }

  /// Navigate to the next mission in the sequence
  void navigateToNextMission({
    required MissionRequirement mission,
    required int nextIndex,
    required List<MissionRequirement> missionsList,
  }) {
    if (!mounted || isDisposing) return;

    final route = orchestrator.getMissionExecutionRoute(mission);
    final total = totalMissions ?? missionsList.length;

    context.pushReplacement(
      route,
      extra: {
        'alarmId': alarmId,
        'missionRequirement': mission,
        'missions': missionsList,
        'missionIndex': nextIndex,
        'totalMissions': total,
        'isEarlyWake': isEarlyWake,
      },
    );
  }

  /// Navigate to the success screen
  Future<void> navigateToSuccessScreen() async {
    if (!mounted || isDisposing) return;

    final previewParam = previewMode ? '&previewMode=true' : '';
    final earlyWakeParam = isEarlyWake ? '&isEarlyWake=true' : '';
    final route = '/missions/success?alarmId=$alarmId$previewParam$earlyWakeParam';
    debugPrint('✅ Navigating to: $route');

    if (previewMode) {
      await context.push(route);
      if (!mounted || isDisposing) return;

      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      }
      return;
    }

    context.go(route);
  }

  /// Build the timeout progress bar widget
  Widget buildTimeoutProgressBar() {
    Color progressColor;
    if (timeoutProgress < 0.5) {
      progressColor = AppColorsNew.success;
    } else if (timeoutProgress < 0.8) {
      progressColor = AppColorsNew.warning;
    } else {
      progressColor = AppColorsNew.destructive;
    }

    return Container(
      height: AppTokens.s1,
      color: AppColorsNew.overlay,
      child: LinearProgressIndicator(
        value: timeoutProgress,
        backgroundColor: AppColorsNew.transparent,
        valueColor: AlwaysStoppedAnimation<Color>(progressColor),
      ),
    );
  }

  /// Build the intermediate success overlay widget
  Widget buildIntermediateSuccessOverlay(BuildContext context) {
    return Container(
      color: AppColorsNew.success,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle,
              size: AppTokens.iconDisplay,
              color: AppColorsNew.white,
            ),
            SizedBox(height: AppTokens.s4),
            Text(
              'Mission Complete!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColorsNew.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
