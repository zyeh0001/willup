import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/vibration_service.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/presentation/mission_execution_mixin.dart';
import 'package:willup/features/missions/services/alarm_config_saver.dart';
import 'package:willup/features/missions/services/shake_detector_service.dart';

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
    this.isEarlyWake = false,
  });

  final String alarmId;
  final int targetCount;
  final double sensitivity;
  final bool previewMode;
  final List<MissionRequirement>? missions;
  final int? missionIndex;
  final int? totalMissions;
  final bool isEarlyWake;

  @override
  ConsumerState<ShakeExecutionScreen> createState() =>
      _ShakeExecutionScreenState();
}

class _ShakeExecutionScreenState extends ConsumerState<ShakeExecutionScreen>
    with SingleTickerProviderStateMixin, MissionExecutionMixin {
  final ShakeDetectorService _shakeDetector = ShakeDetectorService();

  int _currentShakeCount = 0;
  late AnimationController _shakeAnimationController;
  late Animation<double> _shakeAnimation;

  // MissionExecutionMixin required getters
  @override
  String get alarmId => widget.alarmId;

  @override
  bool get previewMode => widget.previewMode;

  @override
  List<MissionRequirement>? get missions => widget.missions;

  @override
  int? get missionIndex => widget.missionIndex;

  @override
  int? get totalMissions => widget.totalMissions;

  @override
  bool get isEarlyWake => widget.isEarlyWake;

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
        resetIdleTimer();
      }
    }, sensitivity: widget.sensitivity);

    // Pause alarm in non-preview mode
    if (!widget.previewMode) {
      pauseAlarm();

      // Save alarm configuration for timeout resume
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await AlarmConfigSaver.saveFromProvider(
          ref.read(alarmsProvider),
          widget.alarmId,
        );
      });
    } else {
      debugPrint('🎯 Preview mode: skipping alarm pause and timeout setup');
    }

    // Initialize mission execution (handles timeout setup and lifecycle observer)
    initMissionExecution();
  }

  /// Handle mission completion
  Future<void> _onMissionComplete() async {
    debugPrint(
      '✅ Shake mission complete! Reached target: ${widget.targetCount}',
    );

    // Stop shake detection
    _shakeDetector.stopListening();

    await cancelMissionTimeout();
    await handleMissionCompletion(showIntermediateSuccess: true);
  }

  @override
  void dispose() {
    debugPrint('⏰ ShakeExecutionScreen dispose');

    // Stop shake detection
    _shakeDetector.stopListening();

    // Dispose animation controller
    _shakeAnimationController.dispose();

    // Disable wakelock
    WakelockPlus.disable();
    debugPrint('⏰ Wakelock disabled');

    disposeMissionExecution();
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
                child: SafeArea(child: buildTimeoutProgressBar()),
              ),

            // Main content centered
            Center(
              child: Padding(
                padding: EdgeInsets.all(AppTokens.s6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Instructional text
                    Text(
                      'Shake your phone!',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColorsNew.missionShake,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: AppTokens.s9),

                    // Animated phone icon
                    AnimatedBuilder(
                      animation: _shakeAnimation,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _shakeAnimation.value,
                          child: Container(
                            width: AppTokens.s13,
                            height: AppTokens.s13,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColorsNew.missionShake.withValues(
                                alpha: 0.15,
                              ),
                              border: Border.all(
                                color: AppColorsNew.missionShake,
                                width: AppTokens.borderWidthHeavy,
                              ),
                            ),
                            child: Icon(
                              Icons.phone_android,
                              size: AppTokens.iconDisplay,
                              color: AppColorsNew.missionShake,
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: AppTokens.s9),

                    // Shake count display
                    Text(
                      '$_currentShakeCount / ${widget.targetCount}',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColorsNew.missionShake,
                      ),
                    ),

                    SizedBox(height: AppTokens.s5),

                    // Progress indicator
                    SizedBox(
                      width: AppTokens.s14,
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppColorsNew.missionShake.withValues(
                          alpha: 0.2,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColorsNew.missionShake,
                        ),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    SizedBox(height: AppTokens.s3),

                    // Progress percentage
                    Text(
                      '${(progress * 100).toInt()}% Complete',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColorsNew.foregroundMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showingIntermediateSuccess)
              Positioned.fill(child: buildIntermediateSuccessOverlay(context)),
          ],
        ),
      ),
    );
  }
}
