import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/presentation/mission_execution_mixin.dart';
import 'package:willup/features/missions/presentation/mission_initializer_mixin.dart';
import 'package:willup/features/missions/presentation/widgets/shape_drawing_canvas.dart';
import 'package:willup/features/missions/services/shape_validator.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';

/// Shape Execution Screen for mission completion
/// User draws a shape on canvas and it's validated against the target
class ShapeExecutionScreen extends ConsumerStatefulWidget {
  const ShapeExecutionScreen({
    super.key,
    required this.alarmId,
    required this.eligibleShapes,
    required this.passingScore,
    this.previewMode = false,
    this.missions,
    this.missionIndex,
    this.totalMissions,
    this.skipAfterAttempts = 8,
    this.disableSkip = false,
    this.isEarlyWake = false,
  });

  final String alarmId;
  final List<ShapeType> eligibleShapes;
  final double passingScore;
  final bool previewMode;
  final List<MissionRequirement>? missions;
  final int? missionIndex;
  final int? totalMissions;
  final int skipAfterAttempts; // Number of failed attempts before skip appears
  final bool disableSkip; // If true, skip button never appears
  final bool isEarlyWake;

  @override
  ConsumerState<ShapeExecutionScreen> createState() =>
      _ShapeExecutionScreenState();
}

class _ShapeExecutionScreenState extends ConsumerState<ShapeExecutionScreen>
    with MissionExecutionMixin, MissionInitializerMixin {
  final ShapeValidator _validator = ShapeValidator();

  late ShapeType _targetShape;
  bool _shouldClearCanvas = false;

  // Validation state
  bool _isValidating = false;
  ShapeValidationResult? _lastResult;
  bool _showResult = false;
  int _failedAttempts = 0;
  double _bestScore = 0;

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

  // MissionInitializerMixin required getters
  @override
  String get missionAlarmId => widget.alarmId;

  @override
  bool get missionPreviewMode => widget.previewMode;

  @override
  void initState() {
    super.initState();

    // Randomly select target shape from eligible shapes
    final random = Random();
    _targetShape =
        widget.eligibleShapes[random.nextInt(widget.eligibleShapes.length)];

    debugPrint('🎯 ShapeExecutionScreen initState:');
    debugPrint('   - targetShape: $_targetShape');
    debugPrint('   - passingScore: ${widget.passingScore}');
    debugPrint('   - previewMode: ${widget.previewMode}');

    // Enable wakelock
    WakelockPlus.enable();

    // Initialize mission with proper config save ordering (config BEFORE pause)
    // This uses MissionInitializerMixin to ensure timeout resume works correctly
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await initMissionWithConfig();
    });

    // Initialize mission execution (handles timeout setup and lifecycle observer)
    initMissionExecution();
  }

  void _onStrokeActivity() {
    if (!widget.previewMode) {
      resetIdleTimer();
    }
  }

  Future<void> _onStrokeComplete(List<Offset> points) async {
    if (_isValidating) return;

    setState(() {
      _isValidating = true;
      _showResult = false;
    });

    // Validate the stroke
    final result = await _validator.validate(
      points: points,
      target: _targetShape,
      threshold: widget.passingScore,
    );

    if (!mounted) return;

    setState(() {
      _isValidating = false;
      _lastResult = result;
      _showResult = true;
      if (result.score > _bestScore) {
        _bestScore = result.score;
      }
      if (!result.passed) {
        _failedAttempts++;
      }
    });

    debugPrint(
      '🎨 Shape validation: score=${(result.score * 100).toInt()}%, passed=${result.passed}',
    );

    if (result.passed) {
      // Success!
      await _onMissionComplete();
    } else {
      // Failed - trigger haptic feedback and allow retry
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        await Vibration.vibrate(duration: 300);
      }

      // Clear canvas after delay
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      setState(() {
        _shouldClearCanvas = true;
        _showResult = false;
        _lastResult = null;
      });
    }
  }

  void _onCanvasCleared() {
    // Schedule setState for after the current build phase to avoid build errors
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _shouldClearCanvas = false;
        });
      }
    });
  }

  Future<void> _onMissionComplete() async {
    debugPrint('✅ Shape mission complete!');

    await cancelMissionTimeout();
    await handleMissionCompletion(showIntermediateSuccess: true);
  }

  @override
  void dispose() {
    disposeMissionExecution();
    WakelockPlus.disable();
    super.dispose();
  }

  String _getShapeDisplayName(ShapeType shape) {
    switch (shape) {
      case ShapeType.circle:
        return 'Circle';
      case ShapeType.triangle:
        return 'Triangle';
      case ShapeType.square:
        return 'Square';
    }
  }

  IconData _getShapeIcon(ShapeType shape) {
    switch (shape) {
      case ShapeType.circle:
        return Icons.circle_outlined;
      case ShapeType.triangle:
        return Icons.change_history;
      case ShapeType.square:
        return Icons.crop_square;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: widget.previewMode,
      onPopInvokedWithResult: (didPop, result) {
        // Clean up on back press in preview mode
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: Stack(
          children: [
            // Timeout progress bar at top
            if (!widget.previewMode)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(child: buildTimeoutProgressBar()),
              ),

            // Main content
            SafeArea(
              child: Padding(
                padding: EdgeInsets.all(AppTokens.s6),
                child: Column(
                  children: [
                    SizedBox(height: AppTokens.s5),

                    // Target shape icon
                    Container(
                      width: AppTokens.s10,
                      height: AppTokens.s10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColorsNew.missionShape.withValues(
                          alpha: 0.15,
                        ),
                        border: Border.all(
                          color: AppColorsNew.missionShape,
                          width: AppTokens.borderWidthStrong,
                        ),
                      ),
                      child: Icon(
                        _getShapeIcon(_targetShape),
                        size: AppTokens.icon3Xl,
                        color: AppColorsNew.missionShape,
                      ),
                    ),

                    SizedBox(height: AppTokens.s4),

                    // Instruction text
                    Text(
                      'Draw a ${_getShapeDisplayName(_targetShape)}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColorsNew.missionShape,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: AppTokens.s2),

                    Text(
                      'Score at least ${(widget.passingScore * 100).toInt()}% to pass',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColorsNew.foregroundMuted,
                      ),
                    ),

                    SizedBox(height: AppTokens.s6),

                    // Drawing canvas (takes most of remaining space)
                    Expanded(
                      child: ShapeDrawingCanvas(
                        targetShape: _targetShape,
                        onStrokeComplete: _onStrokeComplete,
                        onStrokeActivity: _onStrokeActivity,
                        shouldClear: _shouldClearCanvas,
                        onCleared: _onCanvasCleared,
                      ),
                    ),

                    SizedBox(height: AppTokens.s6),

                    // Result display area
                    SizedBox(
                      height: AppTokens.s11,
                      child: _buildResultDisplay(),
                    ),

                    if (_failedAttempts >= widget.skipAfterAttempts &&
                        !widget.disableSkip) ...[
                      SizedBox(height: AppTokens.s3),
                      _buildSkipButton(),
                    ],
                  ],
                ),
              ),
            ),

            // Intermediate success overlay
            if (showingIntermediateSuccess)
              Positioned.fill(child: buildIntermediateSuccessOverlay(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildResultDisplay() {
    Widget message;

    if (_isValidating) {
      message = const CircularProgressIndicator();
    } else if (!_showResult || _lastResult == null) {
      message = Text(
        'Draw the shape with one stroke',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColorsNew.foregroundMuted),
        textAlign: TextAlign.center,
      );
    } else {
      final result = _lastResult!;
      final scorePercent = (result.score * 100).toInt();
      message = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            result.passed ? Icons.check_circle : Icons.cancel,
            color: result.passed
                ? AppColorsNew.success
                : AppColorsNew.destructive,
            size: AppTokens.iconXl,
          ),
          SizedBox(width: AppTokens.s3),
          Text(
            result.passed
                ? '$scorePercent% - Great!'
                : '$scorePercent% - Try again',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: result.passed
                  ? AppColorsNew.success
                  : AppColorsNew.destructive,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    final children = <Widget>[Center(child: message)];

    if (_failedAttempts > 0 && !showingIntermediateSuccess) {
      final bestPercent = (_bestScore * 100).toInt();
      final neededPercent = (widget.passingScore * 100).toInt();
      children.add(SizedBox(height: AppTokens.s2));
      children.add(
        Text(
          'Your best: $bestPercent% (need $neededPercent%)',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColorsNew.foregroundMuted),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: children,
    );
  }

  Widget _buildSkipButton() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppTokens.s4),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _skipMission,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColorsNew.destructive,
            foregroundColor: AppColorsNew.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.rLg),
            ),
          ),
          icon: const Icon(Icons.close),
          label: const Text('Skip Mission'),
        ),
      ),
    );
  }

  Future<void> _skipMission() async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Skip Mission?',
      message:
          "You've tried multiple times. Skip this drawing mission to move on?",
      confirmText: 'Skip',
      isDestructive: true,
    );

    if (confirmed == true) {
      await cancelMissionTimeout();
      debugPrint('⏭️ Shape mission skipped after $_failedAttempts attempts');
      await handleMissionCompletion(showIntermediateSuccess: false);
    }
  }
}
