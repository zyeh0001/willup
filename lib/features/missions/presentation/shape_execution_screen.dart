import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/presentation/widgets/shape_drawing_canvas.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';
import 'package:willup/features/missions/services/shape_validator.dart';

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
  });

  final String alarmId;
  final List<ShapeType> eligibleShapes;
  final double passingScore;
  final bool previewMode;
  final List<MissionRequirement>? missions;
  final int? missionIndex;
  final int? totalMissions;

  @override
  ConsumerState<ShapeExecutionScreen> createState() =>
      _ShapeExecutionScreenState();
}

class _ShapeExecutionScreenState extends ConsumerState<ShapeExecutionScreen> {
  final ShapeValidator _validator = ShapeValidator();
  final MissionOrchestrator _orchestrator = MissionOrchestrator();

  late ShapeType _targetShape;
  late _AppLifecycleObserver _lifecycleObserver;
  bool _isDisposing = false;
  bool _navigatingToNextMission = false;
  bool _showingIntermediateSuccess = false;
  bool _shouldClearCanvas = false;

  // Validation state
  bool _isValidating = false;
  ShapeValidationResult? _lastResult;
  bool _showResult = false;
  int _failedAttempts = 0;
  double _bestScore = 0;

  // Idle timer progress tracking
  double _timeoutProgress = 0.0;
  DateTime? _timeoutStartTime;
  Timer? _progressTimer;
  static const _timeoutDuration = 30;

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

    // Only pause alarm and set timeout in non-preview mode
    if (!widget.previewMode) {
      _pauseAlarm();

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _saveAlarmConfigForTimeout();

        await NativeAlarmService.scheduleMissionTimeout(
          alarmId: widget.alarmId,
          timeoutSeconds: 30,
        );
        debugPrint('⏰ Native mission timeout scheduled - 30 seconds');

        _startProgressTimer();
      });
    }

    // Add lifecycle observer
    _lifecycleObserver = _AppLifecycleObserver(onResume: _checkTimeoutOnResume);
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
  }

  Future<void> _pauseAlarm() async {
    try {
      await NativeAlarmService.stopAlarmService();
      debugPrint('🔇 Alarm paused for shape mission execution');
      await NativeAlarmService.setMissionActive(widget.alarmId);
    } catch (e) {
      debugPrint('Failed to pause alarm: $e');
    }
  }

  Future<void> _resetIdleTimer() async {
    if (widget.previewMode) return;

    try {
      await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      await NativeAlarmService.scheduleMissionTimeout(
        alarmId: widget.alarmId,
        timeoutSeconds: 30,
      );
      _startProgressTimer();
    } catch (e) {
      debugPrint('Failed to reset idle timer: $e');
    }
  }

  Future<void> _saveAlarmConfigForTimeout() async {
    if (widget.previewMode) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('timeout_alarm_id', widget.alarmId);
    } catch (e) {
      debugPrint('Failed to save alarm config: $e');
    }
  }

  Future<void> _checkTimeoutOnResume() async {
    if (!mounted || _isDisposing) return;

    final prefs = await SharedPreferences.getInstance();
    final timeoutOccurred = prefs.getBool('timeout_occurred') ?? false;

    if (timeoutOccurred) {
      await prefs.remove('timeout_occurred');
      await prefs.remove('timeout_alarm_id');
      await prefs.remove('timeout_timestamp');

      if (mounted && !_isDisposing) {
        context.go('/alarm-ringing');
      }
    }
  }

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

      if (progress >= 1.0) {
        timer.cancel();
      }
    });
  }

  void _onStrokeActivity() {
    if (!widget.previewMode) {
      _resetIdleTimer();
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

    if (!widget.previewMode) {
      try {
        await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      } catch (e) {
        debugPrint('Failed to cancel timeout: $e');
      }
    }

    await _handleMissionCompletion(showIntermediateSuccess: true);
  }

  @override
  void dispose() {
    _isDisposing = true;
    _progressTimer?.cancel();
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    WakelockPlus.disable();

    if (!widget.previewMode && !_navigatingToNextMission) {
      NativeAlarmService.cancelMissionTimeout(widget.alarmId);
    }

    if (!widget.previewMode) {
      unawaited(NativeAlarmService.clearMissionActive(alarmId: widget.alarmId));
    }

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
                child: SafeArea(child: _buildTimeoutProgressBar()),
              ),

            // Main content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    // Target shape icon
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.missionShape.withValues(alpha: 0.15),
                        border: Border.all(
                          color: AppColors.missionShape,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        _getShapeIcon(_targetShape),
                        size: 40,
                        color: AppColors.missionShape,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Instruction text
                    Text(
                      'Draw a ${_getShapeDisplayName(_targetShape)}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.missionShape,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Score at least ${(widget.passingScore * 100).toInt()}% to pass',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.surfaceA60,
                      ),
                    ),

                    const SizedBox(height: 24),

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

                    const SizedBox(height: 24),

                    // Result display area
                    SizedBox(height: 90, child: _buildResultDisplay()),

                    if (_failedAttempts >= 10) ...[
                      const SizedBox(height: 12),
                      _buildSkipButton(),
                    ],
                  ],
                ),
              ),
            ),

            // Intermediate success overlay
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

  Widget _buildResultDisplay() {
    Widget message;

    if (_isValidating) {
      message = const CircularProgressIndicator();
    } else if (!_showResult || _lastResult == null) {
      message = Text(
        'Draw the shape with one stroke',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.surfaceA60),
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
            color: result.passed ? AppColors.success : AppColors.danger,
            size: 32,
          ),
          const SizedBox(width: 12),
          Text(
            result.passed
                ? '$scorePercent% - Great!'
                : '$scorePercent% - Try again',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: result.passed ? AppColors.success : AppColors.danger,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    }

    final children = <Widget>[Center(child: message)];

    if (_failedAttempts > 0 && !_showingIntermediateSuccess) {
      final bestPercent = (_bestScore * 100).toInt();
      final neededPercent = (widget.passingScore * 100).toInt();
      children.add(const SizedBox(height: 8));
      children.add(
        Text(
          'Your best: $bestPercent% (need $neededPercent%)',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.surfaceA60),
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

  Widget _buildTimeoutProgressBar() {
    Color progressColor;
    if (_timeoutProgress < 0.5) {
      progressColor = AppColors.progressSafe;
    } else if (_timeoutProgress < 0.8) {
      progressColor = AppColors.progressWarning;
    } else {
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

  Widget _buildSkipButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _skipMission,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.onDanger,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.close),
          label: const Text('Skip Mission'),
        ),
      ),
    );
  }

  Future<void> _skipMission() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceA40,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Skip Mission?',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "You've tried multiple times. Skip this drawing mission to move on?",
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.onDanger,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Skip'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!widget.previewMode) {
        await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      }

      debugPrint('⏭️ Shape mission skipped after $_failedAttempts attempts');
      await _handleMissionCompletion(showIntermediateSuccess: false);
    }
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
}
