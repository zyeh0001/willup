import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/presentation/mission_execution_mixin.dart';
import 'package:willup/features/missions/services/camera_service.dart';
import 'package:willup/features/missions/services/selfie_validator.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';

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
    this.skipAfterAttempts = 8,
    this.disableSkip = false,
  });

  final bool requireMirror;
  final String alarmId;
  final List<MissionRequirement>? missions; // List of MissionRequirement
  final int? missionIndex; // Current mission index (0-based)
  final int? totalMissions; // Total number of missions for progress indicator
  final bool
  previewMode; // When true, runs in preview mode without alarm dismissal
  final int skipAfterAttempts; // Number of failed attempts before skip appears
  final bool disableSkip; // If true, skip button never appears

  @override
  ConsumerState<SelfieExecutionScreen> createState() =>
      _SelfieExecutionScreenState();
}

class _SelfieExecutionScreenState extends ConsumerState<SelfieExecutionScreen>
    with MissionExecutionMixin {
  final CameraService _cameraService = CameraService();
  final SelfieValidator _validator = SelfieValidator();

  CameraController? _controller;
  bool _isInitializing = true;
  bool _isValidating = false;
  String? _errorMessage;
  String? _permissionError;
  int _failedAttempts = 0; // Track failed validation attempts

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

    // Pause alarm in non-preview mode
    if (!widget.previewMode) {
      pauseAlarm();

      // Save extended alarm configuration for timeout resume (selfie-specific)
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _saveExtendedAlarmConfigForTimeout();
      });
    } else {
      debugPrint('🎯 Preview mode: skipping alarm pause and timeout setup');
    }

    // Initialize mission execution (handles timeout setup and lifecycle observer)
    initMissionExecution();
  }

  /// Save extended alarm configuration to SharedPreferences for timeout resume.
  /// This selfie-specific version saves additional alarm sound details.
  Future<void> _saveExtendedAlarmConfigForTimeout() async {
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

  Future<void> _initializeCamera() async {
    debugPrint(
      '📸 Starting camera initialization (mission index: ${widget.missionIndex})...',
    );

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
      debugPrint(
        '📸 Initializing camera controller (requireMirror: ${widget.requireMirror}, useFrontCamera: $useFrontCamera)...',
      );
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
    await resetIdleTimer();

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

      // Immediately delete the photo after validation for privacy
      await _cameraService.deletePhoto(photo);

      // Check mounted after async validation
      if (!mounted || isDisposing) {
        debugPrint(
          '⏰ Widget unmounted or disposing after validation, skipping result handling',
        );
        return;
      }

      if (result.success) {
        // Success! Cancel native timeout
        debugPrint('✅ Validation SUCCESS! Cancelling native timeout...');
        await cancelMissionTimeout();

        debugPrint('✅ Validation successful at: ${DateTime.now()}');
        debugPrint('✅ AlarmId: ${widget.alarmId}');

        if (mounted) {
          setState(() {
            _isValidating = false;
          });
        }

        await handleMissionCompletion(showIntermediateSuccess: true);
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
    debugPrint('⏰ dispose() called, isDisposing: $isDisposing');

    // Disable wakelock when leaving mission screen
    WakelockPlus.disable();
    debugPrint('⏰ Wakelock disabled, mission screen disposed');

    // Dispose camera controller directly (synchronous)
    debugPrint('📸 Disposing camera controller...');
    _controller?.dispose();
    _controller = null;
    debugPrint('📸 Camera controller disposed');

    disposeMissionExecution();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Allow back button in preview mode, disable during actual alarm mission
    return PopScope(
      canPop: widget.previewMode,
      child: Scaffold(
        backgroundColor: AppColorsNew.bg,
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
        Positioned(top: 0, left: 0, right: 0, child: buildTimeoutProgressBar()),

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

        // Capture button at bottom (with skip button based on configuration)
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child:
              (_failedAttempts >= widget.skipAfterAttempts &&
                  !widget.disableSkip)
              ? _buildCaptureAndSkipButtons()
              : _buildCaptureButton(),
        ),

        // Loading overlay during validation
        if (_isValidating)
          Positioned.fill(
            child: Container(
              color: AppColorsNew.overlay,
              child: _buildLoading('Validating...'),
            ),
          ),

        // Intermediate success overlay (between missions)
        if (showingIntermediateSuccess)
          Positioned.fill(child: buildIntermediateSuccessOverlay(context)),
      ],
    );
  }

  Widget _buildInstructionText() {
    final instruction = widget.requireMirror
        ? 'Stand in front of the mirror'
        : 'Smile at the camera';

    return Container(
      padding: EdgeInsets.all(AppTokens.s4),
      decoration: BoxDecoration(
        color: AppColorsNew.overlay,
        borderRadius: BorderRadius.circular(AppTokens.rLg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              instruction,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColorsNew.foreground,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          // Info icon button to show tips
          IconButton(
            onPressed: _showTipsDialog,
            icon: const Icon(
              Icons.info_outline,
              color: AppColorsNew.foreground,
            ),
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
            '• Turn on lights or move to a brighter area',
            '• Hold phone at chest level',
            '• Face the mirror directly',
            '• Center yourself in frame',
            '• Ensure face is clearly visible',
          ]
        : [
            '• Turn on lights or move to a brighter area',
            '• Hold phone at arm\'s length',
            '• Look directly at the camera',
            '• Smile widely (show teeth!)',
            '• Ensure face is clearly visible',
          ];

    final tipItems = <Widget>[
      const SizedBox(height: AppTokens.s3), // Space between title and first tip
      ...tips.asMap().entries.map(
        (entry) => Padding(
          padding: EdgeInsets.only(
            bottom: entry.key == tips.length - 1 ? 0 : 6,
          ),
          child: Text(
            entry.value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.2),
          ),
        ),
      ),
    ];

    showConfirmationDialog(
      context: context,
      title: 'Tips for Success',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: tipItems,
      ),
      confirmText: 'Got it!',
      showCancelButton: false,
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: EdgeInsets.all(AppTokens.s4),
      decoration: BoxDecoration(
        color: AppColorsNew.destructive,
        borderRadius: BorderRadius.circular(AppTokens.rLg),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColorsNew.foreground),
          SizedBox(width: AppTokens.s3),
          Expanded(
            child: Text(
              _errorMessage!,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColorsNew.foreground),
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
          width: AppTokens.s10,
          height: AppTokens.s10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _isValidating
                ? AppColorsNew.borderStrong
                : AppColorsNew.foreground,
            border: Border.all(
              color: AppColorsNew.foreground,
              width: AppTokens.borderWidthExtra,
            ),
          ),
          child: _isValidating
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColorsNew.foreground,
                  ),
                )
              : const Icon(
                  Icons.camera_alt,
                  color: AppColorsNew.foreground,
                  size: AppTokens.icon3Xl,
                ),
        ),
      ),
    );
  }

  /// Build capture button with skip button (shown after 8 failed attempts)
  Widget _buildCaptureAndSkipButtons() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppTokens.s6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Skip Mission button
          ElevatedButton.icon(
            onPressed: _skipMission,
            icon: const Icon(Icons.close),
            label: const Text('Skip Mission'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColorsNew.destructive,
              foregroundColor: AppColorsNew.white,
              padding: EdgeInsets.symmetric(
                horizontal: AppTokens.s6,
                vertical: AppTokens.s4,
              ),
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
                    ? AppColorsNew.borderStrong
                    : AppColorsNew.foreground,
                border: Border.all(
                  color: AppColorsNew.foreground,
                  width: AppTokens.borderWidthExtra,
                ),
              ),
              child: _isValidating
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColorsNew.foreground,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      color: AppColorsNew.foreground,
                      size: AppTokens.icon3Xl,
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
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Skip Mission?',
      message:
          'You\'ve made multiple attempts. Skip this mission to dismiss your alarm?',
      confirmText: 'Skip',
      isDestructive: true,
    );

    if (confirmed == true) {
      await cancelMissionTimeout();
      debugPrint('⏭️ Mission skipped after $_failedAttempts attempts');
      await handleMissionCompletion(showIntermediateSuccess: false);
    }
  }

  Widget _buildLoading(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColorsNew.foreground),
          SizedBox(height: AppTokens.s4),
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColorsNew.foreground),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionError() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppTokens.s6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              size: AppTokens.iconDisplay,
              color: AppColorsNew.destructive,
            ),
            SizedBox(height: AppTokens.s6),
            Text(
              _permissionError!,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: AppColorsNew.foreground),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTokens.s6),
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
