import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/core/services/vibration_service.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';
import 'package:willup/features/missions/services/shake_detector_service.dart';

/// Lifecycle observer to check timeout on app resume
class _AppLifecycleObserver extends WidgetsBindingObserver {
  final Future<void> Function() onResume;

  _AppLifecycleObserver({required this.onResume});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResume();
    }
  }
}

/// Shake Execution Screen for mission completion
/// Handles shake detection, counting, and validation
///
/// When [previewMode] is true, the mission runs without alarm context
/// and navigates back to missions page instead of dismissing alarm
class ShakeExecutionScreen extends ConsumerStatefulWidget {
  const ShakeExecutionScreen({
    super.key,
    required this.alarmId,
    required this.targetCount,
    this.sensitivity = 1.6,
    this.previewMode = false,
    this.missions,
    this.missionIndex,
    this.totalMissions,
  });

  final String alarmId;
  final int targetCount;
  final double sensitivity;
  final bool previewMode;
  final List<MissionRequirement>? missions;
  final int? missionIndex;
  final int? totalMissions;

  @override
  ConsumerState<ShakeExecutionScreen> createState() =>
      _ShakeExecutionScreenState();
}

class _ShakeExecutionScreenState extends ConsumerState<ShakeExecutionScreen>
    with SingleTickerProviderStateMixin {
  final ShakeDetectorService _shakeDetector = ShakeDetectorService();
  final MissionOrchestrator _orchestrator = MissionOrchestrator();

  int _currentShakeCount = 0;
  late AnimationController _shakeAnimationController;
  late Animation<double> _shakeAnimation;
  late _AppLifecycleObserver _lifecycleObserver;
  bool _isDisposing = false;
  bool _navigatingToNextMission = false;
  bool _showingIntermediateSuccess = false;

  // Idle timer progress tracking
  double _timeoutProgress = 0.0; // 0.0 to 1.0 (1.0 = timeout)
  DateTime? _timeoutStartTime;
  Timer? _progressTimer;
  static const _timeoutDuration = 30; // 30 seconds

  @override
  void initState() {
    super.initState();

    debugPrint('🎯 ShakeExecutionScreen initState:');
    debugPrint('   - targetCount: ${widget.targetCount}');
    debugPrint('   - sensitivity: ${widget.sensitivity}');
    debugPrint('   - previewMode: ${widget.previewMode}');
    debugPrint('   - missionIndex: ${widget.missionIndex}');
    debugPrint('   - totalMissions: ${widget.totalMissions}');

    // Enable wakelock to prevent screen from sleeping during mission
    WakelockPlus.enable();
    debugPrint('⏰ Wakelock enabled for shake mission');

    // Initialize shake animation controller
    _shakeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // Shake animation: more obvious rotation for better feedback
    _shakeAnimation = Tween<double>(begin: -0.3, end: 0.3).animate(
      CurvedAnimation(
        parent: _shakeAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    // Start shake detection
    _shakeDetector.startListening((count) {
      if (!mounted) return;

      setState(() {
        _currentShakeCount = count;
      });

      // Trigger haptic feedback on each shake (use native vibration pulse on Android)
      if (Platform.isAndroid) {
        VibrationService.triggerMissionVibration();
      } else {
        HapticFeedback.heavyImpact();
      }

      // Trigger shake animation
      _shakeAnimationController.forward(from: 0.0).then((_) {
        if (mounted) {
          _shakeAnimationController.reverse();
        }
      });

      debugPrint('📳 Shake detected! Count: $count / ${widget.targetCount}');

      // Check if target reached
      if (count >= widget.targetCount) {
        _onMissionComplete();
      } else if (!widget.previewMode) {
        // Reset idle timer and progress bar on each shake (non-preview mode only)
        _resetIdleTimer();
        _resetProgressTimer();
      }
    }, sensitivity: widget.sensitivity);

    // Only pause alarm and set timeout in non-preview mode
    if (!widget.previewMode) {
      _pauseAlarm();

      // Schedule native timeout using AlarmManager
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // Save alarm configuration for timeout resume
        await _saveAlarmConfigForTimeout();

        await NativeAlarmService.scheduleMissionTimeout(
          alarmId: widget.alarmId,
          timeoutSeconds: 30,
        );
        debugPrint('⏰ Native mission timeout scheduled - 30 seconds');

        // Start progress bar timer
        _startProgressTimer();
      });
    } else {
      debugPrint('🎯 Preview mode: skipping alarm pause and timeout setup');
    }

    // Add lifecycle observer to check timeout on app resume
    _lifecycleObserver = _AppLifecycleObserver(onResume: _checkTimeoutOnResume);
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
  }

  /// Pause alarm sound during mission execution
  Future<void> _pauseAlarm() async {
    try {
      await NativeAlarmService.stopAlarmService();
      debugPrint('🔇 Alarm paused for shake mission execution');
      await NativeAlarmService.setMissionActive(widget.alarmId);
      debugPrint('📟 Mission marked active for ${widget.alarmId}');
    } catch (e) {
      debugPrint('Failed to pause alarm: $e');
    }
  }

  /// Reset idle timer when user shakes
  Future<void> _resetIdleTimer() async {
    if (widget.previewMode) return;

    debugPrint('🔄 Resetting idle timer due to shake activity');

    try {
      // Cancel and reschedule native timeout
      await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      await NativeAlarmService.scheduleMissionTimeout(
        alarmId: widget.alarmId,
        timeoutSeconds: 30,
      );
      debugPrint('✅ Idle timer reset - 30 seconds');
    } catch (e) {
      debugPrint('Failed to reset idle timer: $e');
    }
  }

  /// Save alarm configuration to SharedPreferences for timeout resume
  Future<void> _saveAlarmConfigForTimeout() async {
    if (widget.previewMode) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('timeout_alarm_id', widget.alarmId);
      debugPrint('💾 Saved alarm config for timeout resume');
    } catch (e) {
      debugPrint('Failed to save alarm config: $e');
    }
  }

  /// Check if timeout occurred while app was backgrounded/phone was asleep
  Future<void> _checkTimeoutOnResume() async {
    debugPrint('⏰ App resumed, checking if native timeout occurred');

    // Check if widget is still mounted before proceeding
    if (!mounted || _isDisposing) {
      debugPrint('⏰ Widget not mounted, skipping timeout check');
      return;
    }

    // Check SharedPreferences to see if native timeout fired
    final prefs = await SharedPreferences.getInstance();
    final timeoutOccurred = prefs.getBool('timeout_occurred') ?? false;

    if (timeoutOccurred) {
      debugPrint(
        '⏰ Native timeout detected! Clearing flag and ensuring navigation',
      );
      // Clear the flag
      await prefs.remove('timeout_occurred');
      await prefs.remove('timeout_alarm_id');
      await prefs.remove('timeout_timestamp');

      // Navigate back to alarm ringing screen if still mounted
      if (mounted && !_isDisposing) {
        debugPrint('⏰ Navigating back to alarm ringing screen');
        context.go('/alarm-ringing');
      }
    }
  }

  /// Start progress timer for visual timeout indication
  void _startProgressTimer() {
    if (widget.previewMode) return;

    _timeoutStartTime = DateTime.now();
    _timeoutProgress = 0.0;

    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _isDisposing) {
        timer.cancel();
        return;
      }

      final elapsed = DateTime.now()
          .difference(_timeoutStartTime!)
          .inMilliseconds;
      final progress = elapsed / (_timeoutDuration * 1000);

      if (mounted) {
        setState(() {
          _timeoutProgress = progress.clamp(0.0, 1.0);
        });
      }

      // Stop timer at 100%
      if (progress >= 1.0) {
        timer.cancel();
      }
    });
  }

  /// Reset progress timer when user shakes
  void _resetProgressTimer() {
    if (widget.previewMode) return;

    _startProgressTimer();
  }

  /// Handle mission completion
  Future<void> _onMissionComplete() async {
    debugPrint(
      '✅ Shake mission complete! Reached target: ${widget.targetCount}',
    );

    // Stop shake detection
    _shakeDetector.stopListening();

    // Cancel timeout (only in non-preview mode)
    if (!widget.previewMode) {
      try {
        await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
        debugPrint('✅ Mission timeout cancelled');
      } catch (e) {
        debugPrint('Failed to cancel timeout: $e');
      }
    }

    await _handleMissionCompletion(showIntermediateSuccess: true);
  }

  @override
  void dispose() {
    debugPrint('⏰ ShakeExecutionScreen dispose');
    _isDisposing = true;

    // Cancel progress timer
    _progressTimer?.cancel();

    // Remove lifecycle observer
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);

    // Stop shake detection
    _shakeDetector.stopListening();

    // Dispose animation controller
    _shakeAnimationController.dispose();

    // Disable wakelock
    WakelockPlus.disable();
    debugPrint('⏰ Wakelock disabled');

    // Cancel timeout (only in non-preview mode)
    if (!widget.previewMode && !_navigatingToNextMission) {
      NativeAlarmService.cancelMissionTimeout(widget.alarmId);
    }

    if (!widget.previewMode) {
      unawaited(NativeAlarmService.clearMissionActive(alarmId: widget.alarmId));
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = widget.targetCount > 0
        ? _currentShakeCount / widget.targetCount
        : 0.0;

    return PopScope(
      canPop: widget.previewMode, // Allow back button in preview mode
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && widget.previewMode) {
          // Clean up when back button is pressed in preview mode
          _shakeDetector.stopListening();
        }
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: Stack(
          children: [
            // Thin progress bar at very top (only in non-preview mode)
            if (!widget.previewMode)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(child: _buildTimeoutProgressBar()),
              ),

            // Main content centered
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Instructional text
                    Text(
                      'Shake your phone!',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.missionShake,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 60),

                    // Animated phone icon
                    AnimatedBuilder(
                      animation: _shakeAnimation,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _shakeAnimation.value,
                          child: Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.missionShake.withValues(
                                alpha: 0.15,
                              ),
                              border: Border.all(
                                color: AppColors.missionShake,
                                width: 3,
                              ),
                            ),
                            child: Icon(
                              Icons.phone_android,
                              size: 80,
                              color: AppColors.missionShake,
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 60),

                    // Shake count display
                    Text(
                      '$_currentShakeCount / ${widget.targetCount}',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.missionShake,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Progress indicator
                    SizedBox(
                      width: 250,
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppColors.missionShake.withValues(
                          alpha: 0.2,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.missionShake,
                        ),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Progress percentage
                    Text(
                      '${(progress * 100).toInt()}% Complete',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.surfaceA60,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showingIntermediateSuccess)
              Positioned.fill(
                child: Container(
                  color: AppColors.success,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 80,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Mission Complete!',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleMissionCompletion({
    required bool showIntermediateSuccess,
  }) async {
    if (!mounted || _isDisposing) return;

    final missions = widget.missions;
    final currentIndex = widget.missionIndex;

    if (missions != null && currentIndex != null) {
      final isLastMission = _orchestrator.isLastMission(missions, currentIndex);
      if (!isLastMission) {
        final nextMission = _orchestrator.getNextMission(
          missions,
          currentIndex,
        );
        if (nextMission != null) {
          _navigatingToNextMission = true;
          if (showIntermediateSuccess) {
            setState(() {
              _showingIntermediateSuccess = true;
            });

            await Future.delayed(const Duration(milliseconds: 1500));
            if (!mounted || _isDisposing) return;
          }

          _navigateToNextMission(
            mission: nextMission,
            nextIndex: currentIndex + 1,
            missions: missions,
          );
          return;
        }
      }
    }

    await _navigateToSuccessScreen();
  }

  void _navigateToNextMission({
    required MissionRequirement mission,
    required int nextIndex,
    required List<MissionRequirement> missions,
  }) {
    if (!mounted || _isDisposing) return;

    final route = _orchestrator.getMissionExecutionRoute(mission);
    final total = widget.totalMissions ?? missions.length;

    // Use pushReplacement instead of push to replace current mission screen
    // This prevents navigation stack accumulation and camera resource conflicts
    // The query parameter ensures proper widget rebuild even for same route paths
    context.pushReplacement(
      route,
      extra: {
        'alarmId': widget.alarmId,
        'missionRequirement': mission,
        'missions': missions,
        'missionIndex': nextIndex,
        'totalMissions': total,
      },
    );
  }

  Future<void> _navigateToSuccessScreen() async {
    if (!mounted || _isDisposing) return;

    final previewParam = widget.previewMode ? '&previewMode=true' : '';
    final route = '/missions/success?alarmId=${widget.alarmId}$previewParam';
    debugPrint('✅ Navigating to: $route');

    if (widget.previewMode) {
      await context.push(route);
      if (!mounted || _isDisposing) return;

      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      }
      return;
    }

    context.go(route);
  }

  /// Build thin timeout progress bar at top edge
  Widget _buildTimeoutProgressBar() {
    // Color changes from green -> yellow -> red as timeout approaches
    Color progressColor;
    if (_timeoutProgress < 0.5) {
      // Green for first 50%
      progressColor = AppColors.progressSafe;
    } else if (_timeoutProgress < 0.8) {
      // Yellow for 50-80%
      progressColor = AppColors.progressWarning;
    } else {
      // Red for last 20%
      progressColor = AppColors.progressCritical;
    }

    return Container(
      height: 4,
      color: AppColors.cameraOverlayDim,
      child: LinearProgressIndicator(
        value: _timeoutProgress,
        backgroundColor: Colors.transparent,
        valueColor: AlwaysStoppedAnimation<Color>(progressColor),
      ),
    );
  }
}
