import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/services/camera_service.dart';
import 'package:willup/features/missions/services/mission_orchestrator.dart';
import 'package:willup/features/missions/services/selfie_validator.dart';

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

/// Selfie Execution Screen for mission completion
/// Handles camera preview, photo capture, and validation
///
/// When [previewMode] is true, the mission runs without alarm context
/// and navigates back to missions page instead of dismissing alarm
class SelfieExecutionScreen extends ConsumerStatefulWidget {
  const SelfieExecutionScreen({
    super.key,
    required this.requireMirror,
    required this.alarmId,
    this.missions,
    this.missionIndex,
    this.totalMissions,
    this.previewMode = false,
  });

  final bool requireMirror;
  final String alarmId;
  final List<dynamic>? missions; // List of MissionRequirement
  final int? missionIndex; // Current mission index (0-based)
  final int? totalMissions; // Total number of missions for progress indicator
  final bool previewMode; // When true, runs in preview mode without alarm dismissal

  @override
  ConsumerState<SelfieExecutionScreen> createState() =>
      _SelfieExecutionScreenState();
}

class _SelfieExecutionScreenState extends ConsumerState<SelfieExecutionScreen> {
  final CameraService _cameraService = CameraService();
  final SelfieValidator _validator = SelfieValidator();
  final MissionOrchestrator _orchestrator = MissionOrchestrator();

  CameraController? _controller;
  bool _isInitializing = true;
  bool _isValidating = false;
  bool _showingIntermediateSuccess = false; // Show brief success between missions
  String? _errorMessage;
  String? _permissionError;
  int _failedAttempts = 0; // Track failed validation attempts

  // Idle timer progress tracking
  double _timeoutProgress = 0.0; // 0.0 to 1.0 (1.0 = timeout)
  DateTime? _timeoutStartTime;
  Timer? _progressTimer;
  static const _timeoutDuration = 30; // 30 seconds

  // Lifecycle observer for checking timeout on app resume
  late _AppLifecycleObserver _lifecycleObserver;

  // Flag to prevent multiple cleanup calls
  bool _isDisposing = false;

  @override
  void initState() {
    super.initState();

    debugPrint('🎯 SelfieExecutionScreen initState:');
    debugPrint('   - requireMirror: ${widget.requireMirror}');
    debugPrint('   - missionIndex: ${widget.missionIndex}');
    debugPrint('   - totalMissions: ${widget.totalMissions}');
    debugPrint('   - previewMode: ${widget.previewMode}');

    // Enable wakelock to prevent screen from sleeping during mission
    WakelockPlus.enable();
    debugPrint('⏰ Wakelock enabled for mission execution');

    _initializeCamera();

    // Only pause alarm and set timeout in non-preview mode
    if (!widget.previewMode) {
      // Pause alarm sound when mission starts
      _pauseAlarm();

      // Start mission execution with NATIVE idle timer (survives app lifecycle)
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // Save alarm configuration for timeout resume
        await _saveAlarmConfigForTimeout();

        // Schedule native timeout using AlarmManager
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

  /// Check if timeout occurred while app was backgrounded/phone was asleep
  /// With native timeout, this check is no longer needed as the native receiver handles it
  /// But we keep it to handle the navigation if the timeout occurred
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

      // The native receiver should have already resumed alarm and navigated
      // But ensure we're on the alarm ringing screen
      if (mounted && !_isDisposing) {
        debugPrint('⏰ Ensuring navigation to alarm ringing screen');
        context.go('/alarm-ringing');
      }
    } else {
      debugPrint('⏰ No timeout detected, mission still active');
    }
  }

  /// Save alarm configuration to SharedPreferences for timeout resume
  Future<void> _saveAlarmConfigForTimeout() async {
    try {
      final alarmsAsync = ref.read(alarmsProvider);
      await alarmsAsync.when(
        data: (alarms) async {
          final alarm = alarms.where((a) => a.id == widget.alarmId).firstOrNull;
          if (alarm != null) {
            final prefs = await SharedPreferences.getInstance();

            // Extract alarm sound configuration
            String soundType;
            String soundUri;
            bool soundLoop;

            if (alarm.sound is SystemRingtone) {
              soundType = 'systemRingtone';
              soundUri = (alarm.sound as SystemRingtone).ringtoneId;
              soundLoop = (alarm.sound as SystemRingtone).loop;
            } else if (alarm.sound is AppAsset) {
              soundType = 'appAsset';
              soundUri = (alarm.sound as AppAsset).assetPath;
              soundLoop = (alarm.sound as AppAsset).loop;
            } else if (alarm.sound is FileUri) {
              soundType = 'fileUri';
              soundUri = (alarm.sound as FileUri).uri;
              soundLoop = (alarm.sound as FileUri).loop;
            } else {
              soundType = 'systemRingtone';
              soundUri = 'default';
              soundLoop = true;
            }

            // Save to SharedPreferences with alarm ID prefix
            await prefs.setString(
              'alarm_${widget.alarmId}_title',
              alarm.label.isEmpty ? 'WillUp Alarm' : alarm.label,
            );
            await prefs.setString(
              'alarm_${widget.alarmId}_sound_type',
              soundType,
            );
            await prefs.setString(
              'alarm_${widget.alarmId}_sound_uri',
              soundUri,
            );
            await prefs.setBool(
              'alarm_${widget.alarmId}_sound_loop',
              soundLoop,
            );
            await prefs.setBool(
              'alarm_${widget.alarmId}_extra_loud',
              alarm.volumeRamp.enabled,
            );
            await prefs.setBool(
              'alarm_${widget.alarmId}_vibration_enabled',
              alarm.vibration.enabled,
            );

            debugPrint(
              '💾 Saved alarm config for timeout: sound=$soundType, uri=$soundUri, vibration=${alarm.vibration.enabled}, extraLoud=${alarm.volumeRamp.enabled}',
            );
          }
        },
        loading: () async {},
        error: (_, stackTrace) async {},
      );
    } catch (e) {
      debugPrint('Failed to save alarm configuration for timeout: $e');
    }
  }

  /// Pause alarm sound during mission execution
  Future<void> _pauseAlarm() async {
    try {
      await NativeAlarmService.stopAlarmService();
      debugPrint('🔇 Alarm paused for mission execution');
    } catch (e) {
      debugPrint('Failed to pause alarm: $e');
    }
  }

  /// Start progress timer for visual timeout feedback
  void _startProgressTimer() {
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

      setState(() {
        _timeoutProgress = progress.clamp(0.0, 1.0);
      });

      if (progress >= 1.0) {
        timer.cancel();
      }
    });

    debugPrint('⏱️ Progress timer started');
  }

  /// Reset idle timer when user takes action (photo capture)
  Future<void> _resetIdleTimer() async {
    debugPrint('🔄 Resetting idle timer due to user activity');

    // Cancel and reschedule native timeout (only in non-preview mode)
    if (!widget.previewMode) {
      await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      await NativeAlarmService.scheduleMissionTimeout(
        alarmId: widget.alarmId,
        timeoutSeconds: 30,
      );

      // Restart progress timer
      _startProgressTimer();

      debugPrint('✅ Idle timer reset - 30 seconds from now');
    }
  }

  Future<void> _initializeCamera() async {
    debugPrint('📸 Starting camera initialization (mission index: ${widget.missionIndex})...');

    setState(() {
      _isInitializing = true;
      _permissionError = null;
    });

    try {
      // Add small delay if this is a subsequent mission (not the first)
      // This gives time for the previous mission's camera to fully dispose
      if (widget.missionIndex != null && widget.missionIndex! > 0) {
        debugPrint('📸 Waiting 300ms for previous camera to dispose...');
        await Future.delayed(const Duration(milliseconds: 300));
      }

      // Check camera permission
      debugPrint('📸 Checking camera permission...');
      final hasPermission = await _cameraService.checkPermission();
      if (!hasPermission) {
        debugPrint('📸 No camera permission, requesting...');
        final granted = await _cameraService.requestPermission();
        if (!granted) {
          debugPrint('📸 Camera permission denied by user');
          setState(() {
            _permissionError =
                'Camera permission is required to complete this mission';
            _isInitializing = false;
          });
          return;
        }
        debugPrint('📸 Camera permission granted');
      } else {
        debugPrint('📸 Camera permission already granted');
      }

      // Initialize camera based on mission type
      // Mirror mode (requireMirror=true): Use REAR camera (phone faces mirror, rear camera captures reflection)
      // Selfie mode (requireMirror=false): Use FRONT camera (standard selfie)
      final useFrontCamera = !widget.requireMirror;
      debugPrint('📸 Initializing camera controller (requireMirror: ${widget.requireMirror}, useFrontCamera: $useFrontCamera)...');
      _controller = await _cameraService.initializeCamera(useFrontCamera);
      debugPrint('📸 Camera controller initialized successfully');

      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
        debugPrint('📸 Camera ready for use');
      }
    } catch (e) {
      debugPrint('📸 ❌ Camera initialization failed: $e');
      if (mounted) {
        setState(() {
          _permissionError = 'Failed to initialize camera: $e';
          _isInitializing = false;
        });
      }
    }
  }

  Future<void> _captureAndValidate() async {
    debugPrint('📸 _captureAndValidate called at: ${DateTime.now()}');

    if (_controller == null || !_controller!.value.isInitialized) {
      debugPrint('❌ Camera not initialized');
      return;
    }

    // Reset idle timer when user takes a photo (shows activity)
    await _resetIdleTimer();

    setState(() {
      _isValidating = true;
      _errorMessage = null;
    });
    debugPrint('📸 Set _isValidating = true');

    try {
      // Capture photo
      debugPrint('📸 Capturing photo...');
      final photo = await _cameraService.capturePhoto();
      debugPrint('📸 Photo captured: ${photo.path}');

      // Validate photo
      debugPrint(
        '📸 Starting validation (requireMirror: ${widget.requireMirror})...',
      );
      final result = await _validator.validate(photo, widget.requireMirror);
      debugPrint(
        '📸 Validation result: success=${result.success}, error=${result.errorMessage}',
      );

      // Check mounted after async validation
      if (!mounted || _isDisposing) {
        debugPrint(
          '⏰ Widget unmounted or disposing after validation, skipping result handling',
        );
        return;
      }

      if (result.success) {
        // Success! Cancel native timeout (only in non-preview mode)
        if (!widget.previewMode) {
          debugPrint('✅ Validation SUCCESS! Cancelling native timeout...');
          await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
          debugPrint('✅ Native timeout cancelled');
        }

        debugPrint(
          '✅ Validation successful at: ${DateTime.now()}',
        );
        debugPrint('✅ AlarmId: ${widget.alarmId}');
        debugPrint('✅ Mounted: $mounted');

        if (mounted) {
          // Reset validating state before navigation
          setState(() {
            _isValidating = false;
          });

          // DEBUG: Log mission context
          debugPrint('🔍 DEBUG: widget.missions = ${widget.missions}');
          debugPrint('🔍 DEBUG: widget.missionIndex = ${widget.missionIndex}');
          debugPrint('🔍 DEBUG: widget.totalMissions = ${widget.totalMissions}');

          // Check if there are more missions to complete
          if (widget.missions != null && widget.missionIndex != null) {
            debugPrint('🔍 DEBUG: Entering multi-mission flow...');

            final missions = widget.missions!
                .cast<MissionRequirement>(); // Cast to proper type
            final currentIndex = widget.missionIndex!;

            debugPrint('🔍 DEBUG: missions.length = ${missions.length}');
            debugPrint('🔍 DEBUG: currentIndex = $currentIndex');

            // Check if this is the last mission
            final isLast = _orchestrator.isLastMission(missions, currentIndex);

            debugPrint('🔍 DEBUG: isLastMission = $isLast');

            if (!isLast) {
              // More missions remain - show brief success message then navigate to next mission
              final nextMission =
                  _orchestrator.getNextMission(missions, currentIndex);

              debugPrint('🔍 DEBUG: nextMission = $nextMission');

              if (nextMission != null) {
                debugPrint(
                  '✅ More missions remaining. Showing brief success then navigating to next mission (index ${currentIndex + 1})...',
                );

                // Show brief success UI
                setState(() {
                  _showingIntermediateSuccess = true;
                });

                // Schedule navigation to next mission after 1.5 seconds
                Future.delayed(const Duration(milliseconds: 1500)).then((_) {
                  debugPrint('✅ 1.5 second delay complete, checking if mounted...');
                  debugPrint('✅ Mounted: $mounted');

                  if (!mounted) {
                    debugPrint('❌ Widget not mounted, cannot navigate to next mission');
                    return;
                  }

                  debugPrint('✅ Navigating to next mission now...');
                  debugPrint('✅ Next mission: $nextMission');
                  debugPrint('✅ Next index: ${currentIndex + 1}');

                  try {
                    // Use pushReplacement to replace current screen with next mission
                    // This ensures the route actually changes even though path is the same
                    context.pushReplacement(
                      '/missions/execute',
                      extra: {
                        'alarmId': widget.alarmId,
                        'missionRequirement': nextMission,
                        'missions': missions,
                        'missionIndex': currentIndex + 1,
                        'totalMissions': widget.totalMissions,
                      },
                    );
                    debugPrint('✅ Navigation call complete (pushReplacement)');
                  } catch (e) {
                    debugPrint('❌ Navigation failed: $e');
                  }
                });
                return;
              } else {
                debugPrint('🔍 DEBUG: nextMission is null, falling through to success screen');
              }
            } else {
              debugPrint('🔍 DEBUG: This is the last mission, going to success screen');
            }
          } else {
            debugPrint('🔍 DEBUG: No mission context, going to success screen');
          }

          // No more missions or no mission context - navigate to success screen
          debugPrint('✅ All missions complete! Navigating to success screen');
          final previewParam = widget.previewMode ? '&previewMode=true' : '';
          final route = '/missions/success?alarmId=${widget.alarmId}$previewParam';
          debugPrint('✅ Navigating to: $route');
          context.go(route);
          debugPrint('✅ context.go() called successfully');
        } else {
          debugPrint('❌ Widget not mounted, cannot navigate');
        }
      } else {
        // Validation failed - show error (native timeout continues running)
        debugPrint('❌ Validation FAILED: ${result.errorMessage}');

        if (mounted) {
          setState(() {
            _errorMessage = result.errorMessage;
            _isValidating = false;
            _failedAttempts++; // Increment failed attempts
          });
          debugPrint(
            '❌ Error message displayed to user (failed attempts: $_failedAttempts)',
          );
        }
      }
    } catch (e) {
      debugPrint('💥 Exception during capture/validate: $e');
      debugPrint('💥 Stack trace: ${StackTrace.current}');

      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to capture photo: $e';
          _isValidating = false;
        });
      }
    }
  }

  @override
  void dispose() {
    debugPrint('⏰ dispose() called, isDisposing: $_isDisposing');

    // Cancel progress timer
    _progressTimer?.cancel();

    // Disable wakelock when leaving mission screen
    WakelockPlus.disable();
    debugPrint('⏰ Wakelock disabled, mission screen disposed');

    // Remove lifecycle observer
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);

    // Dispose camera controller directly (synchronous)
    debugPrint('📸 Disposing camera controller...');
    _controller?.dispose();
    _controller = null;
    debugPrint('📸 Camera controller disposed');

    // Cancel native timeout when leaving mission screen
    // (This happens when mission succeeds or user navigates away)
    if (!_isDisposing) {
      _isDisposing = true;
      // Only cancel timeout in non-preview mode
      if (!widget.previewMode) {
        debugPrint('⏰ Cancelling native mission timeout from dispose');
        NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      }
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Allow back button in preview mode, disable during actual alarm mission
    return PopScope(
      canPop: widget.previewMode,
      child: Scaffold(
        backgroundColor: AppColors.surfaceA10,
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    if (_permissionError != null) {
      return _buildPermissionError();
    }

    if (_isInitializing) {
      return _buildLoading('Initializing camera...');
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return _buildLoading('Camera not available');
    }

    return Stack(
      children: [
        // Camera preview
        Positioned.fill(child: CameraPreview(_controller!)),

        // Thin progress bar at very top
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildTimeoutProgressBar(),
        ),

        // Instruction text at top
        Positioned(
          top: 24,
          left: 24,
          right: 24,
          child: _buildInstructionText(),
        ),

        // Mission progress indicator removed per user request

        // Error message (if any)
        if (_errorMessage != null)
          Positioned(
            bottom: 160,
            left: 24,
            right: 24,
            child: _buildErrorMessage(),
          ),

        // Capture button at bottom (with skip button if 8+ attempts)
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: _failedAttempts >= 8
              ? _buildCaptureAndSkipButtons()
              : _buildCaptureButton(),
        ),

        // Loading overlay during validation
        if (_isValidating)
          Positioned.fill(
            child: Container(
              color: AppColors.validationOverlay,
              child: _buildLoading('Validating...'),
            ),
          ),

        // Intermediate success overlay (between missions)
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
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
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
    );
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
      // Red for final 20%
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

  Widget _buildInstructionText() {
    final instruction = widget.requireMirror
        ? 'Stand in front of the mirror'
        : 'Smile at the camera';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cameraOverlay,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              instruction,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          // Info icon button to show tips
          IconButton(
            onPressed: _showTipsDialog,
            icon: const Icon(Icons.info_outline, color: AppColors.textPrimary),
            tooltip: 'Show tips',
          ),
        ],
      ),
    );
  }


  /// Show tips dialog with helpful hints
  void _showTipsDialog() {
    final tips = widget.requireMirror
        ? [
            'Turn on lights or move to a brighter area',
            'Hold phone at chest level',
            'Face the mirror directly',
            'Center yourself in frame',
            'Ensure face is clearly visible',
          ]
        : [
            'Turn on lights or move to a brighter area',
            'Hold phone at arm\'s length',
            'Look directly at the camera',
            'Smile widely (show teeth!)',
            'Ensure face is clearly visible',
          ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceA40,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Tips for Success',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: tips
              .map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tip,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryA10,
                  foregroundColor: AppColors.textOnPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Got it!'),
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.textPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureButton() {
    return Center(
      child: GestureDetector(
        onTap: _isValidating ? null : _captureAndValidate,
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _isValidating ? AppColors.surfaceA40 : AppColors.primaryA10,
            border: Border.all(color: AppColors.textPrimary, width: 4),
          ),
          child: _isValidating
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.textPrimary,
                  ),
                )
              : const Icon(
                  Icons.camera_alt,
                  color: AppColors.textPrimary,
                  size: 40,
                ),
        ),
      ),
    );
  }

  /// Build capture button with skip button (shown after 8 failed attempts)
  Widget _buildCaptureAndSkipButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Skip Mission button
          ElevatedButton.icon(
            onPressed: _skipMission,
            icon: const Icon(Icons.close),
            label: const Text('Skip Mission'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.onDanger,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            ),
          ),

          // Capture button
          GestureDetector(
            onTap: _isValidating ? null : _captureAndValidate,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isValidating
                    ? AppColors.surfaceA40
                    : AppColors.primaryA10,
                border: Border.all(color: AppColors.textPrimary, width: 4),
              ),
              child: _isValidating
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.textPrimary,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      color: AppColors.textPrimary,
                      size: 40,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Skip mission after 8 failed attempts
  Future<void> _skipMission() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
          'You\'ve made multiple attempts. Skip this mission to dismiss your alarm?',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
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
                  onPressed: () => Navigator.of(context).pop(true),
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
      // Cancel native timeout (only in non-preview mode)
      if (!widget.previewMode) {
        await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      }

      // Navigate to success screen (mission bypassed)
      debugPrint('⏭️ Mission skipped after $_failedAttempts attempts');

      if (mounted) {
        final previewParam = widget.previewMode ? '&previewMode=true' : '';
        context.go('/missions/success?alarmId=${widget.alarmId}$previewParam');
      }
    }
  }

  Widget _buildLoading(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primaryA10),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              size: 80,
              color: AppColors.danger,
            ),
            const SizedBox(height: 24),
            Text(
              _permissionError!,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _initializeCamera,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
